import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TableView tableView({required bool showResults}) => TableView(
  phase: showResults ? SessionPhase.roundSettled : SessionPhase.playerTurns,
  roundNumber: 1,
  potUnits: 100,
  reserveUnits: 20,
  viewerBalanceUnits: 100,
  viewerMainBetUnits: 5,
  viewerSideBetUnits: 5,
  viewerReady: true,
  bettingPlayers: const ['you', 'bot1'],
  readyPlayers: const ['you', 'bot1'],
  seats: const [
    SeatView('you', [HandView('you-h1', [], finished: true, surrendered: false,
      doubled: false, total: 19, wagerUnits: 5)]),
    SeatView('bot1', [HandView('bot1-h1', [], finished: true, surrendered: false,
      doubled: false, total: 18, wagerUnits: 5)]),
  ],
  dealerCards: const [],
  hiddenDealerCardCount: showResults ? 0 : 1,
  activePlayerId: null,
  availableActions: const {},
  sideBetSettlementPending: false,
  contributionPerMemberUnits: 0,
  settledSideBets: showResults ? const {
    'you': SideBetResultView(5, true),
    'bot1': SideBetResultView(5, false),
  } : const {},
);

void main() {
  testWidgets('settled results appear at both occupied seats', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: true), viewerId: 'you',
      participantPositions: const {'bot1': 3},
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('side-result-bot1')), findsOneWidget);
  });

  testWidgets('no side outcome labels before settlement', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: false), viewerId: 'you',
      participantPositions: const {'bot1': 3},
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsNothing);
    expect(find.byKey(const ValueKey('side-result-bot1')), findsNothing);
  });
}
