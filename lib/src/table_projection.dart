import 'blackjack_session.dart';
import 'card.dart';
import 'round.dart';
import 'rules.dart';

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
  const HandView(this.handId, this.cards,
      {required this.finished, required this.surrendered,
      required this.doubled});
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
    required this.activePlayerId,
    required this.availableActions,
    required this.sideBetSettlementPending,
    required this.contributionPerMemberUnits,
  });
}

/// Produces a detached view without leaking the dealer's hidden card or
/// another member's bankroll. Never expose FundedRound or WagerLedger directly
/// to an untrusted client.
class TableProjection {
  static TableView forPlayer(BlackjackSession session, String viewerId) {
    final members = session.pool.members.where((m) => m.id == viewerId);
    if (members.length != 1) {
      throw ArgumentError.value(viewerId, 'viewerId', 'Unknown pool member');
    }
    final funded = session.currentRound;
    final round = funded?.round;
    final ledger = funded == null ? null : funded.wagers;
    final dealer = round?.publicDealerCards ?? const <PlayingCard>[];
    final active = round?.activeSeat?.seatId;
    final actions = active == viewerId && funded != null &&
            !funded.isSettlementPending && !funded.isSettled
        ? round!.allowedActions
        : <PlayerAction>{};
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
              for (final hand in seat.hands)
                HandView(hand.id,
                    List.unmodifiable(hand.cards.map((c) => CardFace(c.rank, c.suit))),
                    finished: hand.finished,
                    surrendered: hand.surrendered,
                    doubled: hand.doubled),
            ])),
      ]),
      dealerCards: List.unmodifiable(dealer.map((c) => CardFace(c.rank, c.suit))),
      hiddenDealerCardCount: round == null ? 0 :
          round.dealerCards.length - dealer.length,
      activePlayerId: active,
      availableActions: Set.unmodifiable(actions),
      sideBetSettlementPending: funded?.isSideBetSettlementPending ?? false,
      contributionPerMemberUnits: funded?.settlementContributionPerMemberUnits ?? 0,
    );
  }
}
