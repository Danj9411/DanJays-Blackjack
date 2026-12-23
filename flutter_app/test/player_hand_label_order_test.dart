import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('local hand shows total above bet with cards between', (tester) async {
    const hand = HandView('you-h1', [], finished: false,
      surrendered: false, doubled: false, total: 18, wagerUnits: 5);
    const view = TableView(
      phase: SessionPhase.playerTurns,
      roundNumber: 1,
      potUnits: 100,
      reserveUnits: 20,
      viewerBalanceUnits: 100,
      viewerMainBetUnits: 5,
      viewerSideBetUnits: null,
      viewerReady: true,
      bettingPlayers: ['you'],
      readyPlayers: ['you'],
      seats: [SeatView('you', [hand])],
      dealerCards: [],
      hiddenDealerCardCount: 1,
      activePlayerId: 'you',
      availableActions: {},
      sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.pumpWidget(const MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: 'you',
    )));
    final total = find.byKey(const ValueKey('hand-total-you-h1'));
    final bet = find.byKey(const ValueKey('hand-bet-you-h1'));
    expect(total, findsOneWidget);
    expect(find.text('Total: 18'), findsOneWidget);
    expect(find.text('18'), findsNothing);
    expect(bet, findsOneWidget);
    expect(tester.getTopLeft(total).dy, lessThan(tester.getTopLeft(bet).dy));
    expect(find.text('\$1.25'), findsOneWidget);
    expect(find.text('Bet: \$1.25'), findsNothing);
  });
}
