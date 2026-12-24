import 'config.dart';
import 'equal_pool.dart';
import 'funded_round.dart';
import 'insurance_settlement.dart';
import 'round.dart';
import 'rules.dart';
import 'session_events.dart';
import 'shoe.dart';

enum SessionPhase {
  idle, betting, roundActive, insuranceDecision, playerTurns,
  settlementPending, roundSettled,
}

/// Coordinates betting readiness and transitions between funded rounds.
class BlackjackSession {
  final PoolLedger pool;
  final Shoe shoe;
  final RulesConfig config;
  final DateTime Function() _clock;
  /// Side wager limits are independent of main wagers. Defaults preserve
  /// legacy sessions that used the main table minimum and no side maximum.
  final int sideMinimumBetUnits;
  final int? sideMaximumBetUnits;
  FundedRound? _current;
  int _completedRounds = 0;
  List<String>? _bettingPlayers;
  DateTime? _bettingDeadline;
  final Map<String, int> _bets = {};
  final Map<String, int> _sideBets = {};
  final Set<String> _ready = {};
  final List<SessionEvent> _events = [];
  bool _settlementRecorded = false;
  bool _pendingRecorded = false;
  bool _sidePendingRecorded = false;
  bool _sideSettledRecorded = false;
  bool _insuranceRequiredRecorded = false;

  BlackjackSession(this.pool, this.shoe,
      {this.config = const RulesConfig(), DateTime Function()? clock,
      int? sideMinimumBetUnits, this.sideMaximumBetUnits})
      : _clock = clock ?? DateTime.now,
        sideMinimumBetUnits = sideMinimumBetUnits ?? pool.minimumBetUnits {
    config.validate();
    if (shoe.configuredDecks != null && shoe.configuredDecks != config.decks) {
      throw ArgumentError('Shoe deck count does not match rules configuration');
    }
    if (this.sideMinimumBetUnits <= 0 ||
        (sideMaximumBetUnits != null &&
            sideMaximumBetUnits! < this.sideMinimumBetUnits)) {
      throw ArgumentError('Invalid side-bet limits');
    }
  }

  FundedRound? get currentRound => _current;
  int get completedRounds => _completedRounds;
  bool get isBettingOpen => _bettingPlayers != null;
  DateTime? get bettingDeadline => _bettingDeadline;
  List<String> get bettingPlayers => List.unmodifiable(_bettingPlayers ?? const <String>[]);
  Map<String, int> get submittedBets => Map.unmodifiable(_bets);
  Map<String, int> get submittedSideBets => Map.unmodifiable(_sideBets);
  Set<String> get readyPlayers => Set.unmodifiable(_ready);
  List<SessionEvent> get events => List.unmodifiable(_events);
  List<SessionEvent> eventsAfter(int sequence) {
    if (sequence < 0) throw ArgumentError.value(sequence, 'sequence');
    return List.unmodifiable(_events.where((e) => e.sequence > sequence));
  }

  void _record(SessionEventType type, {String? playerId, int? amountUnits}) {
    _events.add(SessionEvent(_events.length + 1, type, _completedRounds + 1,
        playerId: playerId, amountUnits: amountUnits));
  }

  void _recordSettlementStatus() {
    final funded = _current;
    if (funded == null) return;
    if (funded.sideStakes.isNotEmpty) {
      if (funded.isSideBetSettlementPending && !_sidePendingRecorded) {
        _record(SessionEventType.sideBetSettlementPending);
        _sidePendingRecorded = true;
      }
      if (funded.areSideBetsSettled && !_sideSettledRecorded) {
        _record(SessionEventType.sideBetSettlementCompleted);
        _sideSettledRecorded = true;
      }
    }
    if (funded.isInsuranceDecision && !funded.isSettlementPending &&
        !_insuranceRequiredRecorded) {
      _record(SessionEventType.insuranceRequired);
      _insuranceRequiredRecorded = true;
    }
    if (!funded.isSideBetSettlementPending && funded.isSettlementPending &&
        !_pendingRecorded) {
      _record(SessionEventType.settlementPending);
      _pendingRecorded = true;
    }
    if (funded.isSettled && !_settlementRecorded) {
      _record(SessionEventType.settlementCompleted);
      _settlementRecorded = true;
    }
  }

  SessionPhase get phase {
    if (isBettingOpen) return SessionPhase.betting;
    final funded = _current;
    if (funded == null) return SessionPhase.idle;
    if (funded.isSettlementPending) return SessionPhase.settlementPending;
    if (funded.isSettled) return SessionPhase.roundSettled;
    return switch (funded.round.phase) {
      RoundPhase.insuranceDecision => SessionPhase.insuranceDecision,
      RoundPhase.playerTurns => SessionPhase.playerTurns,
      _ => SessionPhase.roundActive,
    };
  }

  void openBetting(List<String> playerIds, {Duration? timeout}) {
    if (_current != null || isBettingOpen) {
      throw StateError('A round or betting window is already active');
    }
    if (pool.isClosed || pool.isBetting || pool.needsReplenishment) {
      throw StateError('Pool is not available for a new betting window');
    }
    if (timeout != null && timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout');
    }
    if (playerIds.isEmpty || playerIds.length > config.maxSeats ||
        playerIds.any((id) => id.isEmpty) ||
        playerIds.toSet().length != playerIds.length) {
      throw ArgumentError('Invalid betting participants');
    }
    final members = pool.members.map((member) => member.id).toSet();
    if (!members.containsAll(playerIds)) {
      throw ArgumentError('Betting participants must be pool members');
    }
    if (playerIds.length > 2 && config.decks < 2) {
      throw ArgumentError('Tables with more than two players require two decks');
    }
    _bettingPlayers = List.unmodifiable(playerIds);
    _bettingDeadline = timeout == null ? null : _clock().add(timeout);
    _bets.clear();
    _sideBets.clear();
    _ready.clear();
    _record(SessionEventType.bettingOpened);
  }

  bool expireBetting() {
    final deadline = _bettingDeadline;
    if (!isBettingOpen || deadline == null || _clock().isBefore(deadline)) {
      return false;
    }
    _clearBetting();
    _record(SessionEventType.bettingExpired);
    return true;
  }

  void _validateProposedBet(String playerId) {
    final units = _bets[playerId];
    final sideUnits = _sideBets[playerId] ?? 0;
    final members = pool.members.where((member) => member.id == playerId);
    if (units == null || units < pool.minimumBetUnits ||
        (sideUnits != 0 && (sideUnits < sideMinimumBetUnits ||
            (sideMaximumBetUnits != null && sideUnits > sideMaximumBetUnits!))) ||
        members.length != 1 || members.single.balanceUnits < units + sideUnits) {
      throw StateError('Missing, invalid, or unfunded bet for $playerId');
    }
  }

  void submitBet(String playerId, int units) {
    _requireBettingPlayer(playerId);
    if (_ready.contains(playerId)) {
      throw StateError('Ready players cannot change their bet');
    }
    if (units < pool.minimumBetUnits) {
      throw ArgumentError.value(units, 'units', 'Below table minimum');
    }
    final members = pool.members.where((member) => member.id == playerId);
    if (members.length != 1 ||
        members.single.balanceUnits < units + (_sideBets[playerId] ?? 0)) {
      throw StateError('Player is not seated or cannot afford bet');
    }
    _bets[playerId] = units;
    _record(SessionEventType.betSubmitted, playerId: playerId, amountUnits: units);
  }

  /// Optional v1 three-card side bet. Both wagers must be affordable.
  void submitSideBet(String playerId, int units) {
    _requireBettingPlayer(playerId);
    if (_ready.contains(playerId)) {
      throw StateError('Unready before changing a side bet');
    }
    if (units < sideMinimumBetUnits ||
        (sideMaximumBetUnits != null && units > sideMaximumBetUnits!)) {
      throw ArgumentError.value(units, 'units', 'Outside side-bet limits');
    }
    final main = _bets[playerId];
    if (main == null) throw StateError('Submit a main bet first');
    final members = pool.members.where((member) => member.id == playerId);
    if (members.length != 1 || members.single.balanceUnits < main + units) {
      throw StateError('Player cannot afford combined wagers');
    }
    _sideBets[playerId] = units;
    _record(SessionEventType.sideBetSubmitted,
        playerId: playerId, amountUnits: units);
  }

  void withdrawSideBet(String playerId) {
    _requireBettingPlayer(playerId);
    if (_ready.contains(playerId)) {
      throw StateError('Unready before withdrawing a side bet');
    }
    if (_sideBets.remove(playerId) == null) {
      throw StateError('No submitted side bet to withdraw');
    }
    _record(SessionEventType.sideBetWithdrawn, playerId: playerId);
  }

  void withdrawBet(String playerId) {
    _requireBettingPlayer(playerId);
    if (_ready.contains(playerId)) {
      throw StateError('Unready before withdrawing a bet');
    }
    if (_bets.remove(playerId) == null) {
      throw StateError('No submitted bet to withdraw');
    }
    if (_sideBets.remove(playerId) != null) {
      _record(SessionEventType.sideBetWithdrawn, playerId: playerId);
    }
    _record(SessionEventType.betWithdrawn, playerId: playerId);
  }

  FundedRound? markReady(String playerId) {
    _requireBettingPlayer(playerId);
    _validateProposedBet(playerId);
    if (!_ready.add(playerId)) {
      throw StateError('Player is already ready');
    }
    final players = _bettingPlayers!;
    if (_ready.length != players.length) {
      _record(SessionEventType.playerReady, playerId: playerId);
      return null;
    }
    try {
      if (pool.isClosed || pool.isBetting || pool.needsReplenishment) {
        throw StateError('Pool is no longer available for betting');
      }
      for (final id in players) {
        _validateProposedBet(id);
      }
      final seats = [
        for (final id in players)
          RoundSeat(id, additionalStakeUnits:
              ((pool.members.singleWhere((m) => m.id == id).balanceUnits -
                  (_sideBets[id] ?? 0)) ~/ _bets[id]!) - 1),
      ];
      final funded = _startFundedRound(seats, Map<String, int>.of(_bets),
          sideStakes: Map<String, int>.of(_sideBets));
      _clearBetting();
      _record(SessionEventType.playerReady, playerId: playerId);
      _recordRoundStarted(funded);
      return funded;
    } catch (_) {
      _ready.remove(playerId);
      rethrow;
    }
  }

  void _recordRoundStarted(FundedRound funded) {
    _pendingRecorded = false;
    _settlementRecorded = false;
    _sidePendingRecorded = false;
    _sideSettledRecorded = false;
    _insuranceRequiredRecorded = false;
    _record(SessionEventType.roundStarted);
    _recordSettlementStatus();
  }

  void unready(String playerId) {
    _requireBettingPlayer(playerId);
    if (!_ready.remove(playerId)) throw StateError('Player is not ready');
    _record(SessionEventType.playerUnready, playerId: playerId);
  }

  void cancelBetting() {
    if (!isBettingOpen) throw StateError('No betting window is open');
    _clearBetting();
    _record(SessionEventType.bettingCancelled);
  }

  void _clearBetting() {
    _bettingPlayers = null;
    _bettingDeadline = null;
    _bets.clear();
    _sideBets.clear();
    _ready.clear();
  }

  void _requireBettingPlayer(String playerId) {
    if (expireBetting() || _bettingPlayers?.contains(playerId) != true) {
      throw StateError('Player is not in an active betting window');
    }
  }

  FundedRound startRound(List<RoundSeat> seats, Map<String, int> stakes,
      {Map<String, int> sideStakes = const {}}) {
    if (isBettingOpen) {
      throw StateError('Finish or cancel the betting window first');
    }
    final funded = _startFundedRound(seats, stakes, sideStakes: sideStakes);
    _recordRoundStarted(funded);
    return funded;
  }

  FundedRound _startFundedRound(List<RoundSeat> seats, Map<String, int> stakes,
      {Map<String, int> sideStakes = const {}}) {
    if (_current != null) {
      throw StateError('Complete the current round before starting another');
    }
    final round = BlackjackRound(shoe, seats, config: config);
    final funded = FundedRound(pool, round, stakes, sideStakes: sideStakes,
        sideMinimumBetUnits: sideMinimumBetUnits,
        sideMaximumBetUnits: sideMaximumBetUnits);
    funded.start();
    _current = funded;
    return funded;
  }

  void act(String playerId, PlayerAction action) {
    final funded = _current;
    if (funded == null) throw StateError('No active round');
    funded.act(playerId, action);
    _record(SessionEventType.playerActionAccepted, playerId: playerId);
    _recordSettlementStatus();
  }

  void chooseInsurance(String playerId, InsuranceChoice choice) {
    final funded = _current;
    if (funded == null) throw StateError('No active round');
    funded.chooseInsurance(playerId, choice);
    _record(SessionEventType.insuranceChosen, playerId: playerId);
    _recordSettlementStatus();
  }

  int fundPendingSettlement() {
    final funded = _current;
    if (funded == null) throw StateError('No active round');
    final contribution = funded.fundPendingSettlement();
    _recordSettlementStatus();
    return contribution;
  }

  void observeRoundStatus() => _recordSettlementStatus();

  void completeRound() {
    final funded = _current;
    if (funded == null || !funded.isSettled ||
        funded.round.phase != RoundPhase.finished) {
      throw StateError('Round must finish financial settlement first');
    }
    final reshuffle = funded.round.shouldReshuffleAtBoundary();
    funded.round.collectDiscards();
    if (reshuffle) shoe.reshuffleAtBoundary();
    _recordSettlementStatus();
    _record(SessionEventType.roundClosed);
    _current = null;
    _completedRounds++;
  }
}
