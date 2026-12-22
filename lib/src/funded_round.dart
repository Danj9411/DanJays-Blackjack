import 'equal_pool.dart';
import 'insurance_settlement.dart';
import 'round.dart';
import 'round_settlement.dart';
import 'rules.dart';
import 'wager_ledger.dart';

/// Coordinates gameplay, wagers and an optional insurance decision window.
class FundedRound {
  final PoolLedger pool;
  final BlackjackRound round;
  final Map<String, int> stakes;

  /// Enables the new post-payout reserve rule. Kept opt-in until the new
  /// side-bet and contribution-pause lifecycle can service reserve shortfalls.
  /// Existing main-hand-only rounds retain their previous settlement contract.
  final bool enforceSettlementReserve;
  int get _settlementReserveUnits =>
      enforceSettlementReserve ? pool.reserveUnits : 0;

  final Map<String, InsuranceChoice> _choices = {};
  WagerLedger? _wagers;
  List<WagerResult>? _pendingResults;
  bool _settled = false;
  bool _insuranceOffered = false;

  FundedRound(this.pool, this.round, Map<String, int> stakes,
      {this.enforceSettlementReserve = false})
      : stakes = Map.unmodifiable(stakes);

  WagerLedger get wagers {
    final value = _wagers;
    if (value == null) throw StateError('Round not started');
    return value;
  }

  bool get isSettled => _settled;
  bool get isSettlementPending => _pendingResults != null;
  int get settlementShortfallUnits => _pendingResults == null
      ? 0 : wagers.requiredSettlementTopUpUnits(_pendingResults!,
          reserveUnits: _settlementReserveUnits);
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
    final results = _pendingResults;
    if (results == null || _settled || round.phase != RoundPhase.finished) {
      throw StateError('No completed round awaiting settlement');
    }
    final each = wagers.transaction(() {
      final contribution = wagers.settleWithEqualFunding(results,
          reserveUnits: _settlementReserveUnits);
      pool.finishBetting(wagers);
      return contribution;
    });
    _pendingResults = null;
    _settled = true;
    return each;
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
        stakes.values.any((v) => v <= 0)) {
      throw ArgumentError('Exactly one positive initial stake per seat required');
    }
    round.shoe.ensureAvailable(2 * (round.seats.length + 1));
    for (final seat in round.seats) {
      final member = pool.members.where((m) => m.id == seat.seatId);
      if (member.length != 1 || member.single.balanceUnits < stakes[seat.seatId]!) {
        throw StateError('Unfunded player stake');
      }
    }
    final ledger = pool.beginBetting();
    try {
      ledger.transaction(() => round.transaction(() {
        for (final seat in round.seats) {
          ledger.place(seat.seatId, seat.hands.first.id, stakes[seat.seatId]!);
        }
        _wagers = ledger;
        round.start(offerInsurance: true);
        _insuranceOffered = isInsuranceDecision;
        _settleIfFinished();
      }));
    } catch (_) {
      _wagers = null;
      _insuranceOffered = false;
      _pendingResults = null;
      _settled = false;
      pool.abortBetting(ledger);
      rethrow;
    }
  }

  void chooseInsurance(String playerId, InsuranceChoice choice) {
    if (!isInsuranceDecision || _wagers == null) {
      throw StateError('No insurance decision pending');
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
    if (_settled || _wagers == null || round.activeSeat?.seatId != playerId ||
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
    if (_settled || round.phase != RoundPhase.finished) return;
    final results = _insuranceOffered
        ? InsuranceSettlement.resultsForRound(round, wagers, _choices)
        : RoundSettlement.resultsForRound(round);
    if (wagers.requiredSettlementTopUpUnits(results,
        reserveUnits: _settlementReserveUnits) > 0) {
      _pendingResults = results;
      return;
    }
    wagers.settleBatch(results, reserveUnits: _settlementReserveUnits);
    pool.finishBetting(wagers);
    _settled = true;
  }
}
