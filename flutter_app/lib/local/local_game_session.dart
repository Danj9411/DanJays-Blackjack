import 'dart:math';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

import 'local_table_settings.dart';

/// Local host for a human and configurable bots. All wagers, actions and
/// payouts go through the backend; Flutter receives a player projection.
class LocalGameSession {
  LocalGameSession._(this.session, this.settings) {
    _registerAi(aiId);
  }

  static const playerId = 'you';
  static const aiId = 'bot1';

  final BlackjackSession session;
  final LocalTableSettings settings;
  final Map<String, AiPlayerController> _bots = {};
  final Map<String, int> aiSeatPositions = {aiId: 3};
  final Map<String, String> aiNames = {};
  final Map<String, AiBettingProfile> aiBettingProfiles = {};
  final Map<String, AiPersonality> aiPersonalities = {};
  final Map<String, AiPersonalityBets> _personalityBets = {};
  final Set<String> _customBetting = {};
  final Random _random = Random();
  final AiNamePool _namePool = AiNamePool(originalAiNames);
  int _nextBotNumber = 2;

  void _registerAi(String id) {
    final personality = AiPersonality.values[_random.nextInt(AiPersonality.values.length)];
    aiPersonalities[id] = personality;
    _personalityBets[id] = AiPersonalityBets(personality);
    _bots[id] = AiPlayerController(session, id,
      policy: PersonalityAiDecisionPolicy(personality));
    aiNames[id] = _namePool.next('AI ${id.substring(3)}');
    aiBettingProfiles[id] = const AiBettingProfile();
  }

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
      sideMinimumBetUnits: chosen.sideMinimumBetUnits,
      sideMaximumBetUnits: chosen.sideMaximumBetUnits,
    );
    session.openBetting(const [playerId, aiId]);
    return LocalGameSession._(session, chosen);
  }

  List<String> get participants => [playerId, ..._bots.keys];

  bool get canManageSeats => session.phase == SessionPhase.betting &&
      session.currentRound == null && !session.pool.isBetting &&
      session.submittedBets.isEmpty && session.submittedSideBets.isEmpty &&
      session.readyPlayers.isEmpty;

  void configureAiPersonality(String id, AiPersonality personality) {
    if (!_bots.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'Not a seated AI');
    }
    if (!canManageSeats) {
      throw StateError('AI personality can only change before wagers are submitted');
    }
    aiPersonalities[id] = personality;
    _personalityBets[id] = AiPersonalityBets(personality);
    _bots[id] = AiPlayerController(session, id,
      policy: PersonalityAiDecisionPolicy(personality));
    _customBetting.remove(id);
    aiBettingProfiles[id] = const AiBettingProfile();
  }

  void configureAiBetting(String id, {required int mainBetMultiplier,
      required bool placeSideBet}) {
    if (!_bots.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'Not a seated AI');
    }
    if (!canManageSeats) {
      throw StateError('AI betting can only change before wagers are submitted');
    }
    if (mainBetMultiplier < 1 || mainBetMultiplier > 5) {
      throw ArgumentError.value(mainBetMultiplier, 'mainBetMultiplier');
    }
    aiBettingProfiles[id] = AiBettingProfile(
      mainBetMultiplier: mainBetMultiplier, placeSideBet: placeSideBet);
    _customBetting.add(id);
  }

  /// Only remove bots at a clean betting boundary; color-up is handled by
  /// the existing pool ledger, never by the AI personality code.
  void removeAi(String id) {
    if (!_bots.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'Not a seated AI');
    }
    if (!canManageSeats) {
      throw StateError('Finish the current hand and clear bets before changing seats');
    }
    final memberCount = session.pool.members.length;
    final potAfter = session.pool.potUnits -
        session.pool.potUnits ~/ memberCount;
    final reserveAfter = session.pool.minimumBetUnits * 2 * (memberCount - 1);
    if (potAfter < reserveAfter) {
      throw StateError('Replenish the shared pot before removing this AI');
    }
    session.cancelBetting();
    session.pool.leave(id);
    _bots.remove(id);
    aiSeatPositions.remove(id);
    aiNames.remove(id);
    aiBettingProfiles.remove(id);
    aiPersonalities.remove(id);
    _personalityBets.remove(id);
    _customBetting.remove(id);
    session.openBetting(participants);
  }

  /// Move a seated AI into the local player's old seat without touching
  /// participants, bankrolls, wagers, or personality settings.
  void swapAiWithLocalSeat(String id, {
    required int localSeatPosition,
    required int targetSeatPosition,
  }) {
    if (!canManageSeats) {
      throw StateError('Finish the current hand and clear bets before changing seats');
    }
    if (localSeatPosition < 1 || localSeatPosition > 7 ||
        targetSeatPosition < 1 || targetSeatPosition > 7 ||
        localSeatPosition == targetSeatPosition ||
        aiSeatPositions[id] != targetSeatPosition ||
        aiSeatPositions.containsValue(localSeatPosition)) {
      throw ArgumentError.value(targetSeatPosition, 'targetSeatPosition',
          'Invalid AI seat swap');
    }
    aiSeatPositions[id] = localSeatPosition;
  }

  String addAiAtSeat(int position, {required int localSeatPosition}) {
    if (position < 1 || position > 7 || position == localSeatPosition ||
        aiSeatPositions.containsValue(position)) {
      throw ArgumentError.value(position, 'position', 'Seat is not empty');
    }
    if (!canManageSeats) {
      throw StateError('AI can only join before betting begins');
    }
    if (participants.length >= session.config.maxSeats) {
      throw StateError('The table is full');
    }
    if (participants.length >= 2 && session.config.decks < 2) {
      throw StateError('More than two players requires at least two decks');
    }
    final id = 'bot${_nextBotNumber++}';
    session.cancelBetting();
    session.pool.join(id, isHuman: false, balanceUnits: 4000);
    _registerAi(id);
    aiSeatPositions[id] = position;
    session.openBetting(participants);
    return id;
  }

  TableView get playerView => TableProjection.forPlayer(session, playerId);
  /// Debug-only quarter-unit total for this table. Between rounds this is the
  /// shared pot plus seated member balances; during a round it is
  /// [WagerLedger.totalUnits] (ledger balances + pot + escrow). Wallet balances
  /// outside the table are intentionally excluded.
  int get debugTableCashUnits {
    final funded = session.currentRound;
    if (funded != null) return funded.wagers.totalUnits;
    final pool = session.pool;
    return pool.members.fold<int>(pool.potUnits,
        (total, member) => total + member.balanceUnits);
  }

  bool get canLeave => session.currentRound == null;
  int get minimumBetUnits => session.pool.minimumBetUnits;
  int get smallestChipUnits => settings.smallestChipUnits;
  int? get maximumBetUnits => settings.maximumBetUnits;
  int get sideMinimumBetUnits => settings.sideMinimumBetUnits;
  int? get sideMaximumBetUnits => settings.sideMaximumBetUnits;
  int get affordableBetUnits => playerView.viewerBalanceUnits;

  String? get activeHumanHandId {
    final round = session.currentRound?.round;
    if (round?.activeSeat?.seatId != playerId) return null;
    return round?.activeHand?.id;
  }

  /// Propose both human wagers before readiness. The session/ledger validates
  /// them again and moves money only when the funded round begins.
  void betAndDeal(int units, {int sideBetUnits = 0}) {
    if (session.phase != SessionPhase.betting) {
      throw StateError('Betting is not open');
    }
    if (units < minimumBetUnits || units % smallestChipUnits != 0 ||
        units > affordableBetUnits ||
        (maximumBetUnits != null && units > maximumBetUnits!)) {
      throw ArgumentError.value(units, 'units', 'Invalid main wager');
    }
    if (sideBetUnits < 0 ||
        (sideBetUnits > 0 && (!settings.sideBetsEnabled ||
            sideBetUnits < sideMinimumBetUnits ||
            sideBetUnits % smallestChipUnits != 0 ||
            (sideMaximumBetUnits != null && sideBetUnits > sideMaximumBetUnits!))) ||
        units + sideBetUnits > affordableBetUnits) {
      throw ArgumentError.value(sideBetUnits, 'sideBetUnits',
          'Invalid, disabled, or unaffordable side wager');
    }
    // Prepare all bot bets first so an unaffordable AI cannot cause a partial
    // submission of human or other bot wagers.
    final plans = <String, (int, int?)>{};
    for (final id in _bots.keys) {
      final bankroll = session.pool.members.singleWhere((m) => m.id == id).balanceUnits;
      final int main;
      final int? side;
      if (_customBetting.contains(id)) {
        final profile = aiBettingProfiles[id]!;
        main = profile.mainWager(minimumBetUnits, bankroll,
          maximumUnits: maximumBetUnits);
        side = settings.sideBetsEnabled
            ? profile.sideWager(sideMinimumBetUnits, bankroll - main)
            : null;
      } else {
        final personality = _personalityBets[id]!;
        main = personality.mainWager(minimumBetUnits, maximumBetUnits, bankroll);
        side = settings.sideBetsEnabled
            ? personality.sideWager(sideMinimumBetUnits, sideMaximumBetUnits,
                bankroll - main)
            : null;
      }
      if (main < minimumBetUnits || main > bankroll ||
          (maximumBetUnits != null && main > maximumBetUnits!) ||
          (side != null && (side < sideMinimumBetUnits ||
              side > bankroll - main ||
              (sideMaximumBetUnits != null && side > sideMaximumBetUnits!)))) {
        throw StateError('AI wager failed affordability or table-limit validation');
      }
      plans[id] = (main, side);
    }
    session.submitBet(playerId, units);
    if (sideBetUnits > 0) session.submitSideBet(playerId, sideBetUnits);
    for (final entry in plans.entries) {
      session.submitBet(entry.key, entry.value.$1);
      final side = entry.value.$2;
      if (side != null) session.submitSideBet(entry.key, side);
      session.markReady(entry.key);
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
