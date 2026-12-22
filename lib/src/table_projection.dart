import 'blackjack_session.dart';
import 'card.dart';
import 'funded_round.dart';
import 'hand.dart';
import 'insurance_settlement.dart';
import 'rules.dart';
import 'wager_ledger.dart';

/// A card face without the physical shoe identifier.
class CardFace {
  final Rank rank;
  final Suit suit;
  const CardFace(this.rank, this.suit);
}

/// Immutable public hand information. No mutable engine objects escape.
class HandView {
  final String handId;
  final List<CardFace> cards;
  final bool finished;
  final bool surrendered;
  final bool doubled;
  final int? wagerUnits;
  final WagerOutcome? settledOutcome;
  final int? netResultUnits;
  final int? total;
  final bool isSoft;
  const HandView(this.handId, this.cards,
      {required this.finished, required this.surrendered,
      required this.doubled, this.wagerUnits, this.settledOutcome,
      this.netResultUnits, this.total, this.isSoft = false});
}

class SeatView {
  final String playerId;
  final List<HandView> hands;
  const SeatView(this.playerId, this.hands);
}

/// Read-only snapshot intended for a single authenticated player.
/// This is not a transport/authentication layer: callers must authenticate
/// viewerId before sending the resulting projection over a network.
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
  });
}

class TableProjection {
  /// Net result for the main wager, excluding any separate insurance/side bets.
  /// Mirrors the quarter-unit payout rules of WagerLedger.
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
    final canShowResults = funded?.isSettled == true &&
        session.phase == SessionPhase.roundSettled && hiddenCount == 0;
    final outcomes = canShowResults ? round!.outcomes() : null;
    // Never calculate a final dealer total from a hidden hole card.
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
                    total: seat.seatId == viewerId ? seat.hands[i].value.total : null,
                    isSoft: seat.seatId == viewerId && seat.hands[i].value.isSoft,
                    wagerUnits: seat.seatId != viewerId ? null :
                        (ledger?.escrow[seat.hands[i].id] ??
                            ((funded?.stakes[viewerId] ?? 0) *
                                (seat.hands[i].doubled ? 2 : 1))),
                    settledOutcome: seat.seatId != viewerId || outcomes == null ? null :
                        _mainOutcome(outcomes[seat.seatId]![i], funded!, seat.seatId, i),
                    netResultUnits: seat.seatId != viewerId || outcomes == null ? null :
                        netMainResult(
                            (funded!.stakes[viewerId] ?? 0) *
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
