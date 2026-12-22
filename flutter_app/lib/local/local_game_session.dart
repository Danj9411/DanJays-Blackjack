import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Local host for a human and one bot. All wagers, actions and payouts go
/// through the existing backend. Flutter receives only a player projection.
class LocalGameSession {
  LocalGameSession._(this.session) {
    _bot = AiPlayerController(session, aiId);
  }

  static const playerId = 'you';
  static const aiId = 'bot1';

  final BlackjackSession session;
  late final AiPlayerController _bot;

  factory LocalGameSession.create() {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join(playerId, isHuman: true, balanceUnits: 4000);
    pool.join(aiId, isHuman: false, balanceUnits: 4000);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(const [playerId, aiId]);
    return LocalGameSession._(session);
  }

  TableView get playerView => TableProjection.forPlayer(session, playerId);
  bool get canLeave => session.currentRound == null;
  int get minimumBetUnits => session.pool.minimumBetUnits;

  /// Chip sizes are expressed in the backend's quarter-dollar units.
  /// The current local table has a quarter-dollar chip as its smallest chip.
  int get smallestChipUnits => 1;

  /// No separate table maximum exists in the current backend. This is the
  /// player's affordable limit, NOT a configured table maximum.
  int get affordableBetUnits => playerView.viewerBalanceUnits;

  /// Only the local host reads the current active hand; the UI receives its ID.
  String? get activeHumanHandId {
    final round = session.currentRound?.round;
    if (round?.activeSeat?.seatId != playerId) return null;
    return round?.activeHand?.id;
  }

  void betAndDeal(int units) {
    if (session.phase != SessionPhase.betting) {
      throw StateError('Betting is not open');
    }
    if (units % smallestChipUnits != 0 || units > affordableBetUnits) {
      throw ArgumentError.value(units, 'units', 'Invalid chip increment or unaffordable wager');
    }
    session.submitBet(playerId, units);
    _bot.betAndReady();
    session.markReady(playerId);
    advanceBot();
  }

  void advanceBot() {
    for (var step = 0; step < 100; step++) {
      if (session.phase == SessionPhase.insuranceDecision &&
          session.currentRound!.pendingInsurancePlayers.contains(aiId)) {
        _bot.declineInsurance();
        continue;
      }
      if (_bot.actIfTurn()) continue;
      return;
    }
    throw StateError('AI action limit exceeded');
  }

  void act(PlayerAction action) {
    if (!playerView.availableActions.contains(action)) {
      throw StateError('Action not available');
    }
    session.act(playerId, action);
    advanceBot();
  }

  bool get canTakeEvenMoney {
    if (session.phase != SessionPhase.insuranceDecision ||
        session.currentRound?.pendingInsurancePlayers.contains(playerId) != true) {
      return false;
    }
    final seat = session.currentRound!.round.seats
        .singleWhere((seat) => seat.seatId == playerId);
    return seat.hands.first.isNatural;
  }

  bool get awaitingHumanInsurance =>
      session.phase == SessionPhase.insuranceDecision &&
      session.currentRound!.pendingInsurancePlayers.contains(playerId);

  void chooseInsurance(InsuranceChoice choice) {
    if (!awaitingHumanInsurance) {
      throw StateError('No insurance choice pending');
    }
    session.chooseInsurance(playerId, choice);
    advanceBot();
  }

  void fundSettlement() {
    if (session.phase != SessionPhase.settlementPending) {
      throw StateError('No settlement is pending');
    }
    session.fundPendingSettlement();
    advanceBot();
  }

  void nextRound() {
    if (session.phase != SessionPhase.roundSettled) {
      throw StateError('Round is not settled');
    }
    session.completeRound();
    if (!session.pool.needsReplenishment) {
      session.openBetting(const [playerId, aiId]);
    }
  }

  void replenishAndOpenBetting() {
    if (session.phase != SessionPhase.idle ||
        !session.pool.needsReplenishment) {
      throw StateError('Replenishment not required');
    }
    session.pool.replenish();
    session.openBetting(const [playerId, aiId]);
  }

  void cancelUnfundedBetting() {
    if (session.phase == SessionPhase.betting) {
      session.cancelBetting();
    }
  }
}
