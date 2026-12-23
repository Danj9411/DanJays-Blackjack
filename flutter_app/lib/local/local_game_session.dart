import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

import 'local_table_settings.dart';

/// Local host for a human and configurable bots. All wagers, actions and
/// payouts go through the backend; Flutter receives a player projection.
class LocalGameSession {
  LocalGameSession._(this.session, this.settings) {
    _bots[aiId] = AiPlayerController(session, aiId);
  }

  static const playerId = 'you';
  static const aiId = 'bot1';

  final BlackjackSession session;
  final LocalTableSettings settings;
  final Map<String, AiPlayerController> _bots = {};
  final Map<String, int> aiSeatPositions = {aiId: 3};

  factory LocalGameSession.create({LocalTableSettings? settings}) {
    final chosen = settings ?? LocalTablePreferences.current;
    chosen.validate();
    final pool = PoolLedger(
      minimumBetUnits: chosen.minimumBetUnits,
      initialBuyInUnits: chosen.maximumBetUnits,
    );
    pool.join(playerId, isHuman: true, balanceUnits: 4000);
    pool.join(aiId, isHuman: false, balanceUnits: 4000);
    final session = BlackjackSession(
      pool,
      Shoe(chosen.decks),
      config: RulesConfig(
        decks: chosen.decks,
        dealerHitsSoft17: chosen.dealerHitsSoft17,
      ),
    );
    session.openBetting(const [playerId, aiId]);
    return LocalGameSession._(session, chosen);
  }

  List<String> get participants => [playerId, ..._bots.keys];

  /// Adds a real bot before any bets have been submitted. No financial or
  /// round state is discarded: a nonempty betting window is rejected.
  String addAiAtSeat(int position, {required int localSeatPosition}) {
    if (position < 1 || position > 7 || position == localSeatPosition ||
        aiSeatPositions.containsValue(position)) {
      throw ArgumentError.value(position, 'position', 'Seat is not empty');
    }
    if (session.phase != SessionPhase.betting ||
        session.submittedBets.isNotEmpty || session.readyPlayers.isNotEmpty ||
        session.submittedSideBets.isNotEmpty) {
      throw StateError('AI can only join before betting begins');
    }
    if (participants.length >= session.config.maxSeats) {
      throw StateError('The table is full');
    }
    if (participants.length >= 2 && session.config.decks < 2) {
      throw StateError('More than two players requires at least two decks');
    }
    final id = 'bot${_bots.length + 1}';
    session.cancelBetting();
    session.pool.join(id, isHuman: false, balanceUnits: 4000);
    _bots[id] = AiPlayerController(session, id);
    aiSeatPositions[id] = position;
    session.openBetting(participants);
    return id;
  }

  TableView get playerView => TableProjection.forPlayer(session, playerId);
  bool get canLeave => session.currentRound == null;
  int get minimumBetUnits => session.pool.minimumBetUnits;
  int get smallestChipUnits => settings.smallestChipUnits;
  int? get maximumBetUnits => settings.maximumBetUnits;
  int get affordableBetUnits => playerView.viewerBalanceUnits;

  String? get activeHumanHandId {
    final round = session.currentRound?.round;
    if (round?.activeSeat?.seatId != playerId) return null;
    return round?.activeHand?.id;
  }

  void betAndDeal(int units) {
    if (session.phase != SessionPhase.betting) {
      throw StateError('Betting is not open');
    }
    if (units % smallestChipUnits != 0 ||
        units > affordableBetUnits ||
        (maximumBetUnits != null && units > maximumBetUnits!)) {
      throw ArgumentError.value(units, 'units', 'Invalid chip increment, maximum or unaffordable wager');
    }
    session.submitBet(playerId, units);
    for (final bot in _bots.values) {
      bot.betAndReady();
    }
    session.markReady(playerId);
    advanceBot();
  }

  void advanceBot() {
    for (var step = 0; step < 700; step++) {
      if (session.phase == SessionPhase.insuranceDecision) {
        final pending = session.currentRound!.pendingInsurancePlayers;
        final botId = _bots.keys.where(pending.contains).firstOrNull;
        if (botId != null) {
          _bots[botId]!.declineInsurance();
          continue;
        }
      }
      if (_bots.values.any((bot) => bot.actIfTurn())) continue;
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
      session.openBetting(participants);
    }
  }

  void replenishAndOpenBetting() {
    if (session.phase != SessionPhase.idle ||
        !session.pool.needsReplenishment) {
      throw StateError('Replenishment not required');
    }
    session.pool.replenish();
    session.openBetting(participants);
  }

  void cancelUnfundedBetting() {
    if (session.phase == SessionPhase.betting) {
      session.cancelBetting();
    }
  }
}
