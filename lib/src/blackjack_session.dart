import 'config.dart';
import 'equal_pool.dart';
import 'funded_round.dart';
import 'round.dart';
import 'shoe.dart';

enum SessionPhase {
  idle, betting, roundActive, insuranceDecision, playerTurns,
  settlementPending, roundSettled,
}

/// Coordinates betting readiness and transitions between funded rounds.
/// Player actions and insurance remain on [FundedRound].
class BlackjackSession {
  final PoolLedger pool;
  final Shoe shoe;
  final RulesConfig config;
  final DateTime Function() _clock;
  FundedRound? _current;
  int _completedRounds = 0;
  List<String>? _bettingPlayers;
  DateTime? _bettingDeadline;
  final Map<String, int> _bets = {};
  final Set<String> _ready = {};

  BlackjackSession(this.pool, this.shoe,
      {this.config = const RulesConfig(), DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    config.validate();
    if (shoe.configuredDecks != null && shoe.configuredDecks != config.decks) {
      throw ArgumentError('Shoe deck count does not match rules configuration');
    }
  }

  FundedRound? get currentRound => _current;
  int get completedRounds => _completedRounds;
  bool get isBettingOpen => _bettingPlayers != null;
  DateTime? get bettingDeadline => _bettingDeadline;
  List<String> get bettingPlayers => List.unmodifiable(_bettingPlayers ?? const <String>[]);
  Map<String, int> get submittedBets => Map.unmodifiable(_bets);
  Set<String> get readyPlayers => Set.unmodifiable(_ready);

  /// A read-only projection of the current lifecycle state. Calling this
  /// getter never advances time or mutates a round.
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

  /// Optional deadline. On timeout, the entire uncommitted betting window
  /// is cancelled, with no wagers charged and no automatic ready decisions.
  /// The host must call [expireBetting] to process idle timeouts.
  void openBetting(List<String> playerIds, {Duration? timeout}) {
    if (_current != null || isBettingOpen) {
      throw StateError('A round or betting window is already active');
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
    _ready.clear();
  }

  /// Poll the optional deadline. Returns true only when an open window was
  /// expired and cancelled. Does not touch an active funded round.
  bool expireBetting() {
    final deadline = _bettingDeadline;
    if (!isBettingOpen || deadline == null || _clock().isBefore(deadline)) {
      return false;
    }
    cancelBetting();
    return true;
  }

  /// A bet may be changed until its player is ready. This is a reservation,
  /// not a ledger mutation; FundedRound validates funding at round start.
  void submitBet(String playerId, int units) {
    _requireBettingPlayer(playerId);
    if (_ready.contains(playerId)) {
      throw StateError('Ready players cannot change their bet');
    }
    if (units <= 0) throw ArgumentError.value(units, 'units');
    final member = pool.members.singleWhere((member) => member.id == playerId);
    if (member.balanceUnits < units) {
      throw StateError('Insufficient bankroll for bet');
    }
    _bets[playerId] = units;
  }

  /// Mark a player ready. The last ready player triggers a funded round.
  /// If startup fails, their ready flag is restored and betting stays open.
  FundedRound? markReady(String playerId) {
    _requireBettingPlayer(playerId);
    if (!_bets.containsKey(playerId)) {
      throw StateError('Submit a bet before marking ready');
    }
    if (!_ready.add(playerId)) {
      throw StateError('Player is already ready');
    }
    final players = _bettingPlayers!;
    if (_ready.length != players.length) return null;
    try {
      final seats = [
        for (final id in players)
          RoundSeat(id, additionalStakeUnits:
              (pool.members.singleWhere((m) => m.id == id).balanceUnits ~/ _bets[id]!) - 1),
      ];
      final funded = _startFundedRound(seats, Map<String, int>.of(_bets));
      _bettingPlayers = null;
      _bettingDeadline = null;
      _bets.clear();
      _ready.clear();
      return funded;
    } catch (_) {
      _ready.remove(playerId);
      rethrow;
    }
  }

  /// A player can unready while the betting window remains open.
  void unready(String playerId) {
    _requireBettingPlayer(playerId);
    if (!_ready.remove(playerId)) throw StateError('Player is not ready');
  }

  /// Cancel an uncommitted betting window. No financial state is affected.
  void cancelBetting() {
    if (!isBettingOpen) throw StateError('No betting window is open');
    _bettingPlayers = null;
    _bettingDeadline = null;
    _bets.clear();
    _ready.clear();
  }

  void _requireBettingPlayer(String playerId) {
    if (expireBetting() || _bettingPlayers?.contains(playerId) != true) {
      throw StateError('Player is not in an active betting window');
    }
  }

  /// Existing trusted engine callers can start a funded round directly, but
  /// not while a readiness window or another round is active.
  FundedRound startRound(List<RoundSeat> seats, Map<String, int> stakes) {
    if (isBettingOpen) {
      throw StateError('Finish or cancel the betting window first');
    }
    return _startFundedRound(seats, stakes);
  }

  FundedRound _startFundedRound(List<RoundSeat> seats, Map<String, int> stakes) {
    if (_current != null) {
      throw StateError('Complete the current round before starting another');
    }
    final round = BlackjackRound(shoe, seats, config: config);
    final funded = FundedRound(pool, round, stakes);
    funded.start();
    _current = funded;
    return funded;
  }

  /// Close a fully settled round, return cards to the shoe, and optionally
  /// reshuffle at the round boundary. Never release a pending settlement.
  void completeRound() {
    final funded = _current;
    if (funded == null || !funded.isSettled ||
        funded.round.phase != RoundPhase.finished) {
      throw StateError('Round must finish financial settlement first');
    }
    final reshuffle = funded.round.shouldReshuffleAtBoundary();
    funded.round.collectDiscards();
    if (reshuffle) shoe.reshuffleAtBoundary();
    _current = null;
    _completedRounds++;
  }
}
