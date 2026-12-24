import 'equal_pool.dart';
import 'insurance_settlement.dart';
import 'round.dart';
import 'round_settlement.dart';
import 'rules.dart';
import 'side_bets.dart';
import 'wager_ledger.dart';

/// Coordinates gameplay, side bets, insurance and funded settlement.
/// Settlements require a nonnegative pot; the reserve is enforced by
/// PoolLedger before the next betting window, not during a round.
class FundedRound {
  final PoolLedger pool;
  final BlackjackRound round;
  final Map<String, int> stakes;
  final Map<String, int> sideStakes;
  final SideBetRule sideBetRule;
  final int sideMinimumBetUnits;
  final int? sideMaximumBetUnits;
  static const int _settlementFloorUnits = 0;

  final Map<String, InsuranceChoice> _choices = {};
  WagerLedger? _wagers;
  List<WagerResult>? _pendingResults;
  List<WagerResult>? _pendingSideResults;
  final Map<String, bool> _sideWins = {};
  bool _sideBetsSettled = false;
  bool _settled = false;
  bool _insuranceOffered = false;

  FundedRound(this.pool, this.round, Map<String, int> stakes,
      {Map<String, int> sideStakes = const {}, SideBetRule? sideBetRule,
      int? sideMinimumBetUnits, this.sideMaximumBetUnits})
      : stakes = Map.unmodifiable(stakes),
        sideStakes = Map.unmodifiable(sideStakes),
        sideBetRule = sideBetRule ?? ThreeCardCombinationSideBet(),
        sideMinimumBetUnits = sideMinimumBetUnits ?? pool.minimumBetUnits {
    if (this.sideMinimumBetUnits <= 0 ||
        (sideMaximumBetUnits != null &&
            sideMaximumBetUnits! < this.sideMinimumBetUnits)) {
      throw ArgumentError('Invalid side-bet limits');
    }
  }

  WagerLedger get wagers {
    final value = _wagers;
    if (value == null) throw StateError('Round not started');
    return value;
  }

  bool get isSettled => _settled;
  bool get areSideBetsSettled => _sideBetsSettled;
  Map<String, bool> get sideBetWins => Map.unmodifiable(_sideWins);
  bool get isSideBetSettlementPending => _pendingSideResults != null;
  bool get isSettlementPending => _pendingSideResults != null || _pendingResults != null;

  int get settlementShortfallUnits {
    final sides = _pendingSideResults;
    if (sides != null) {
      return wagers.requiredSettlementTopUpUnits(sides,
          reserveUnits: _settlementFloorUnits, allowPartial: true);
    }
    final mains = _pendingResults;
    return mains == null ? 0 : wagers.requiredSettlementTopUpUnits(mains,
        reserveUnits: _settlementFloorUnits);
  }

  int get settlementContributionPerMemberUnits {
    final shortfall = settlementShortfallUnits;
    if (shortfall == 0) return 0;
    final count = wagers.balances.length;
    return (shortfall + count - 1) ~/ count;
  }

  void addFundsForSettlement(String playerId, int units) {
    if (!isSettlementPending || _settled) {
      throw StateError('No settlement awaiting contributions');
    }
    wagers.addFunds(playerId, units);
  }

  int fundPendingSettlement() {
    final sides = _pendingSideResults;
    if (sides != null && !_settled) {
      final each = wagers.transaction(() => wagers.settleWithEqualFunding(sides,
          reserveUnits: _settlementFloorUnits, allowPartial: true));
      _pendingSideResults = null;
      _sideBetsSettled = true;
      _settleIfFinished();
      return each;
    }
    final results = _pendingResults;
    if (results == null || _settled || round.phase != RoundPhase.finished) {
      throw StateError('No completed round awaiting settlement');
    }
    final each = wagers.transaction(() {
      final contribution = wagers.settleWithEqualFunding(results,
          reserveUnits: _settlementFloorUnits);
      pool.finishBetting(wagers);
      return contribution;
    });
    _pendingResults = null;
    _settled = true;
    return each;
  }

  /// Apply an approved, capacity-aware contribution plan to the currently
  /// pending settlement phase. The ledger validates the exact shortfall and
  /// commits contributions with payouts atomically. The host is responsible
  /// for obtaining approvals and resolving Forfeit & Leave before invoking.
  /// This does not itself remove players or auto-approve any contribution.
  void fundPendingSettlementWithPlan(Map<String, int> contributions) {
    final sides = _pendingSideResults;
    if (sides != null && !_settled) {
      wagers.transaction(() => wagers.settleWithPlannedFunding(sides,
          contributions, reserveUnits: _settlementFloorUnits,
          allowPartial: true));
      _pendingSideResults = null;
      _sideBetsSettled = true;
      _settleIfFinished();
      return;
    }
    final results = _pendingResults;
    if (results == null || _settled || round.phase != RoundPhase.finished) {
      throw StateError('No completed round awaiting settlement');
    }
    wagers.transaction(() {
      wagers.settleWithPlannedFunding(results, contributions,
          reserveUnits: _settlementFloorUnits);
      pool.finishBetting(wagers);
    });
    _pendingResults = null;
    _settled = true;
  }

  bool get isInsuranceDecision => round.phase == RoundPhase.insuranceDecision;
  Map<String, InsuranceChoice> get insuranceChoices => Map.unmodifiable(_choices);
  Set<String> get pendingInsurancePlayers => isInsuranceDecision
      ? round.seats.map((s) => s.seatId).where((id) => !_choices.containsKey(id)).toSet()
      : <String>{};

  void start() {
    if (_wagers != null || round.phase != RoundPhase.notStarted) {
      throw StateError('Round already started');
    }
    final ids = round.seats.map((s) => s.seatId).toSet();
    if (stakes.length != ids.length || !stakes.keys.toSet().containsAll(ids) ||
        stakes.values.any((v) => v <= 0) ||
        sideStakes.keys.any((id) => !ids.contains(id)) ||
        sideStakes.values.any((v) => v < sideMinimumBetUnits ||
            (sideMaximumBetUnits != null && v > sideMaximumBetUnits!))) {
      throw ArgumentError('Invalid main or side wagers');
    }
    round.shoe.ensureAvailable(2 * (round.seats.length + 1));
    for (final seat in round.seats) {
      final id = seat.seatId;
      final member = pool.members.where((m) => m.id == id);
      if (member.length != 1 ||
          member.single.balanceUnits < stakes[id]! + (sideStakes[id] ?? 0)) {
        throw StateError('Unfunded player stake');
      }
    }
    final ledger = pool.beginBetting();
    try {
      ledger.transaction(() => round.transaction(() {
        for (final seat in round.seats) {
          final id = seat.seatId;
          ledger.place(id, seat.hands.first.id, stakes[id]!);
          if (sideStakes.containsKey(id)) {
            ledger.place(id, '$id-side-${sideBetRule.id}', sideStakes[id]!);
          }
        }
        _wagers = ledger;
        round.start(offerInsurance: true);
        _insuranceOffered = isInsuranceDecision;
        _resolveSideBets();
        _settleIfFinished();
      }));
    } catch (_) {
      _wagers = null;
      _insuranceOffered = false;
      _pendingResults = null;
      _pendingSideResults = null;
      _sideWins.clear();
      _sideBetsSettled = false;
      _settled = false;
      pool.abortBetting(ledger);
      rethrow;
    }
  }

  void _resolveSideBets() {
    if (sideStakes.isEmpty) {
      _sideBetsSettled = true;
      return;
    }
    final upcard = round.dealerCards.first;
    final results = <WagerResult>[];
    for (final seat in round.seats) {
      final id = seat.seatId;
      if (!sideStakes.containsKey(id)) continue;
      final won = sideBetRule.wins(seat.hands.first.cards, upcard);
      _sideWins[id] = won;
      results.add(WagerResult(id, '$id-side-${sideBetRule.id}',
          won ? WagerOutcome.sideBetWin : WagerOutcome.loss));
    }
    if (wagers.requiredSettlementTopUpUnits(results,
        reserveUnits: _settlementFloorUnits, allowPartial: true) > 0) {
      _pendingSideResults = results;
      return;
    }
    wagers.settleBatch(results,
        reserveUnits: _settlementFloorUnits, allowPartial: true);
    _sideBetsSettled = true;
  }

  void chooseInsurance(String playerId, InsuranceChoice choice) {
    if (!_sideBetsSettled || isSettlementPending ||
        !isInsuranceDecision || _wagers == null) {
      throw StateError('No insurance decision available');
    }
    if (!pendingInsurancePlayers.contains(playerId)) {
      throw StateError('Unknown player or insurance choice already recorded');
    }
    final choicesBefore = Map<String, InsuranceChoice>.of(_choices);
    final pendingBefore = _pendingResults;
    final settledBefore = _settled;
    try {
      wagers.transaction(() => round.transaction(() {
        InsuranceSettlement.choose(round, wagers, playerId, choice, stakes[playerId]!);
        _choices[playerId] = choice;
        if (pendingInsurancePlayers.isEmpty) {
          round.resolveInsuranceDecision();
          _settleIfFinished();
        }
      }));
    } catch (_) {
      _choices..clear()..addAll(choicesBefore);
      _pendingResults = pendingBefore;
      _settled = settledBefore;
      rethrow;
    }
  }

  void act(String playerId, PlayerAction action) {
    if (!_sideBetsSettled || isSettlementPending || _settled || _wagers == null ||
        round.activeSeat?.seatId != playerId ||
        !round.allowedActions.contains(action)) {
      throw StateError('Illegal or unfunded action');
    }
    final seat = round.activeSeat!;
    final hand = round.activeHand!;
    final handId = hand.id;
    final stake = stakes[playerId]!;
    if (action == PlayerAction.doubleDown || action == PlayerAction.split) {
      if (wagers.balances[playerId]! < stake) {
        throw StateError('Insufficient bankroll for additional wager');
      }
      round.shoe.ensureAvailable(action == PlayerAction.split ? 2 : 1);
    }
    final pendingBefore = _pendingResults;
    final settledBefore = _settled;
    try {
      wagers.transaction(() => round.transaction(() {
        final previousHandIds = seat.hands.map((h) => h.id).toSet();
        round.act(playerId, action);
        if (action == PlayerAction.doubleDown) {
          wagers.increase(playerId, handId, stake);
        } else if (action == PlayerAction.split) {
          final added = seat.hands.where((h) => !previousHandIds.contains(h.id)).toList();
          if (added.length != 1) throw StateError('Unexpected split hand count');
          wagers.place(playerId, added.single.id, stake);
        }
        _settleIfFinished();
      }));
    } catch (_) {
      _pendingResults = pendingBefore;
      _settled = settledBefore;
      rethrow;
    }
  }

  void _settleIfFinished() {
    if (!_sideBetsSettled || _settled || round.phase != RoundPhase.finished) return;
    final results = _insuranceOffered
        ? InsuranceSettlement.resultsForRound(round, wagers, _choices)
        : RoundSettlement.resultsForRound(round);
    if (wagers.requiredSettlementTopUpUnits(results,
        reserveUnits: _settlementFloorUnits) > 0) {
      _pendingResults = results;
      return;
    }
    wagers.settleBatch(results, reserveUnits: _settlementFloorUnits);
    pool.finishBetting(wagers);
    _settled = true;
  }
}
