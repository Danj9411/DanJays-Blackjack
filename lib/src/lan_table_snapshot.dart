import 'table_projection.dart';

/// Converts a viewer-specific projection into a JSON-safe network response.
/// Never serialize the session, round, shoe, or ledgers directly.
class LanTableSnapshot {
  static Map<String, dynamic> encode(TableView view) => {
    'type': 'table',
    'phase': view.phase.name,
    'roundNumber': view.roundNumber,
    'potUnits': view.potUnits,
    'reserveUnits': view.reserveUnits,
    'viewerBalanceUnits': view.viewerBalanceUnits,
    'viewerMainBetUnits': view.viewerMainBetUnits,
    'viewerSideBetUnits': view.viewerSideBetUnits,
    'viewerReady': view.viewerReady,
    'bettingPlayers': view.bettingPlayers,
    'readyPlayers': view.readyPlayers,
    'seats': [
      for (final seat in view.seats) {
        'playerId': seat.playerId,
        'hands': [
          for (final hand in seat.hands) {
            'handId': hand.handId,
            'cards': [for (final card in hand.cards) {
              'rank': card.rank.name, 'suit': card.suit.name,
            }],
            'finished': hand.finished,
            'surrendered': hand.surrendered,
            'doubled': hand.doubled,
          },
        ],
      },
    ],
    'dealerCards': [for (final card in view.dealerCards) {
      'rank': card.rank.name, 'suit': card.suit.name,
    }],
    'hiddenDealerCardCount': view.hiddenDealerCardCount,
    'activePlayerId': view.activePlayerId,
    'availableActions': [for (final action in view.availableActions) action.name],
    'sideBetSettlementPending': view.sideBetSettlementPending,
    'contributionPerMemberUnits': view.contributionPerMemberUnits,
  };
}
