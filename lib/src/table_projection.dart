import 'blackjack_session.dart';
import 'card.dart';
import 'funded_round.dart';
import 'hand.dart';
import 'insurance_settlement.dart';
import 'rules.dart';
import 'wager_ledger.dart';

class CardFace {
  final Rank rank;
  final Suit suit;
  const CardFace(this.rank, this.suit);
}

class HandView {
  final String handId;
  final List<CardFace> cards;
  final bool finished;
  final bool surrendered;
  final bool doubled;
  final bool isNatural;
  final int? wagerUnits;
  final WagerOutcome? settledOutcome;
  final int? netResultUnits;
  final int? total;
  final bool isSoft;
  const HandView(this.handId, this.cards,
      {required this.finished, required this.surrendered,
      required this.doubled, this.isNatural = false,
      this.wagerUnits, this.settledOutcome,
      this.netResultUnits, this.total, this.isSoft = false});
}

class SeatView {
  final String playerId;
  final List<HandView> hands;
  const SeatView(this.playerId, this.hands);
}

/// A settled side bet. Gross payout includes the original stake.
class SideBetResultView {
  final int stakeUnits;
  final bool won;
  const SideBetResultView(this.stakeUnits, this.won);
}

class TableView {
  final SessionPhase phase;
  final int roundNumber;
  final int potUnits;
  final int reserveUnits;
  final int viewerBalanceUnits;
  final int? viewerMainBetUnits;
  final int? viewerSideBetUnits;
  final bool viewerReady;
  final List<String> bettingPlayers;
  final List<String> readyPlayers;
  final List<SeatView> seats;
  final List<CardFace> dealerCards;
  final int hiddenDealerCardCount;
  final int? dealerFinalTotal;
  final bool dealerFinalSoft;
  final String? activePlayerId;
  final Set<PlayerAction> availableActions;
  final bool sideBetSettlementPending;
  final int contributionPerMemberUnits;
  /// Side-bet results become visible after their own settlement, independently
  /// of the main hand and without revealing the dealer's hole card.
  final Map<String, SideBetResultView> settledSideBets;

  const TableView({
    required this.phase,
    required this.roundNumber,
    required this.potUnits,
    required this.reserveUnits,
    required this.viewerBalanceUnits,
    required this.viewerMainBetUnits,
    required this.viewerSideBetUnits,
    required this.viewerReady,
    required this.bettingPlayers,
    required this.readyPlayers,
    required this.seats,
    required this.dealerCards,
    required this.hiddenDealerCardCount,
    this.dealerFinalTotal,
    this.dealerFinalSoft = false,
    required this.activePlayerId,
    required this.availableActions,
    required this.sideBetSettlementPending,
    required this.contributionPerMemberUnits,
    this.settledSideBets = const {},
  });
}

class TableProjection {
  static int netMainResult(int stake, WagerOutcome outcome) {
    final payout = switch (outcome) {
      WagerOutcome.blackjack => stake + (stake * 3 ~/ 2),
      WagerOutcome.win || WagerOutcome.evenMoney => stake * 2,
      WagerOutcome.push => stake,
      WagerOutcome.surrender => stake ~/ 2,
      WagerOutcome.loss => 0,
      _ => throw ArgumentError.value(outcome, 'outcome', 'Not a main-hand result'),
    };
    return payout - stake;
  }

  static TableView forPlayer(BlackjackSession session, String viewerId) {
    final members = session.pool.members.where((m) => m.id == viewerId);
    if (members.length != 1) {
      throw ArgumentError.value(viewerId, 'viewerId', 'Unknown pool member');
    }
    final funded = session.currentRound;
    final round = funded?.round;
    final ledger = funded?.wagers;
    final dealer = round?.publicDealerCards ?? const <PlayingCard>[];
    final hiddenCount = round == null ? 0 : round.dealerCards.length - dealer.length;
    final active = round?.activeSeat?.seatId;
    final actions = active == viewerId && funded != null &&
            !funded.isSettlementPending && !funded.isSettled
        ? round!.allowedActions
        : <PlayerAction>{};
    // Main-hand outcomes still wait for final settlement and dealer reveal.
    final canShowResults = funded?.isSettled == true &&
        session.phase == SessionPhase.roundSettled && hiddenCount == 0;
    // Side bets use only the initial face-up cards and settle at the deal.
    // If their own funding is pending, do not announce a payout yet.
    final canShowSideResults = funded?.areSideBetsSettled == true &&
        funded?.isSideBetSettlementPending == false;
    final outcomes = canShowResults ? round!.outcomes() : null;
    final finalDealerValue = canShowResults ? evaluateHand(round!.dealerCards) : null;
    return TableView(
      phase: session.phase,
      roundNumber: session.completedRounds + 1,
      potUnits: session.pool.potUnits,
      reserveUnits: session.pool.reserveUnits,
      viewerBalanceUnits: ledger?.balances[viewerId] ?? members.single.balanceUnits,
      viewerMainBetUnits: session.isBettingOpen
          ? session.submittedBets[viewerId]
          : funded?.stakes[viewerId],
      viewerSideBetUnits: session.isBettingOpen
          ? session.submittedSideBets[viewerId]
          : funded?.sideStakes[viewerId],
      viewerReady: session.readyPlayers.contains(viewerId),
      bettingPlayers: List.unmodifiable(session.bettingPlayers),
      readyPlayers: List.unmodifiable(session.readyPlayers.toList()),
      seats: List.unmodifiable([
        if (round != null)
          for (final seat in round.seats)
            SeatView(seat.seatId, List.unmodifiable([
              for (var i = 0; i < seat.hands.length; i++)
                HandView(seat.hands[i].id,
                    List.unmodifiable(seat.hands[i].cards.map((c) => CardFace(c.rank, c.suit))),
                    finished: seat.hands[i].finished,
                    surrendered: seat.hands[i].surrendered,
                    doubled: seat.hands[i].doubled,
                    isNatural: seat.hands[i].isNatural,
                    total: seat.hands[i].value.total,
                    isSoft: seat.hands[i].value.isSoft,
                    wagerUnits: ledger?.escrow[seat.hands[i].id] ??
                        ((funded?.stakes[seat.seatId] ?? 0) *
                            (seat.hands[i].doubled ? 2 : 1)),
                    settledOutcome: outcomes == null ? null :
                        _mainOutcome(outcomes[seat.seatId]![i], funded!, seat.seatId, i),
                    netResultUnits: outcomes == null ? null :
                        netMainResult(
                            (funded!.stakes[seat.seatId] ?? 0) *
                                (seat.hands[i].doubled ? 2 : 1),
                            _mainOutcome(outcomes[seat.seatId]![i], funded, seat.seatId, i))),
            ])),
      ]),
      dealerCards: List.unmodifiable(dealer.map((c) => CardFace(c.rank, c.suit))),
      hiddenDealerCardCount: hiddenCount,
      dealerFinalTotal: finalDealerValue?.total,
      dealerFinalSoft: finalDealerValue?.isSoft ?? false,
      activePlayerId: active,
      availableActions: Set.unmodifiable(actions),
      sideBetSettlementPending: funded?.isSideBetSettlementPending ?? false,
      contributionPerMemberUnits: funded?.settlementContributionPerMemberUnits ?? 0,
      settledSideBets: Map.unmodifiable(canShowSideResults ? <String, SideBetResultView>{
        for (final entry in funded!.sideStakes.entries)
          entry.key: SideBetResultView(entry.value, funded.sideBetWins[entry.key]!),
      } : <String, SideBetResultView>{}),
    );
  }

  static WagerOutcome _mainOutcome(HandOutcome outcome, FundedRound funded,
      String playerId, int index) {
    if (index == 0 && funded.insuranceChoices[playerId] == InsuranceChoice.evenMoney) {
      return WagerOutcome.evenMoney;
    }
    return switch (outcome) {
      HandOutcome.blackjack => WagerOutcome.blackjack,
      HandOutcome.win => WagerOutcome.win,
      HandOutcome.loss => WagerOutcome.loss,
      HandOutcome.push => WagerOutcome.push,
      HandOutcome.surrender => WagerOutcome.surrender,
    };
  }
}
