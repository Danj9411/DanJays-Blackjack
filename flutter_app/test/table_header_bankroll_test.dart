import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('bankroll appears in the table header above the dealer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BlackjackTableScreen()));
    final bankroll = find.byKey(const ValueKey('player-bankroll'));
    final dealer = find.byKey(const ValueKey('dealer-felt-area'));
    expect(bankroll, findsOneWidget);
    expect(dealer, findsOneWidget);
    expect(tester.getTopLeft(bankroll).dy, lessThan(tester.getTopLeft(dealer).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('host financial diagnostics are omitted without local cash data', (tester) async {
    const view = TableView(
      phase: SessionPhase.betting, roundNumber: 1,
      potUnits: 40, reserveUnits: 20, viewerBalanceUnits: 80,
      viewerMainBetUnits: null, viewerSideBetUnits: null,
      viewerReady: false, bettingPlayers: ['remote'],
      readyPlayers: [], seats: [], dealerCards: [],
      hiddenDealerCardCount: 0, activePlayerId: null,
      availableActions: {}, sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: 'remote', minimumBetUnits: 5,
      maximumBetUnits: 20,
    )));
    final appBar = find.byType(AppBar);
    expect(find.descendant(of: appBar,
      matching: find.byKey(const ValueKey('player-bankroll'))), findsOneWidget);
    expect(find.byKey(const ValueKey('debug-table-cash')), findsNothing);
    expect(find.byKey(const ValueKey('debug-pot-balance')), findsNothing);
    expect(find.byKey(const ValueKey('financial-debug-row')), findsNothing);
  });
}
