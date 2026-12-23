import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const openingCards = [
  CardFace(Rank.ten, Suit.spades), CardFace(Rank.nine, Suit.hearts),
];

TableView tableView({required bool showResults, bool acted = false,
    bool split = false, bool hit = false}) => TableView(
  phase: SessionPhase.playerTurns,
  roundNumber: 1,
  potUnits: 100,
  reserveUnits: 20,
  viewerBalanceUnits: 100,
  viewerMainBetUnits: 5,
  viewerSideBetUnits: 5,
  viewerReady: true,
  bettingPlayers: const ['you', 'bot1'],
  readyPlayers: const ['you', 'bot1'],
  seats: [
    SeatView('you', [
      HandView('you-h1', hit ? const [...openingCards,
          CardFace(Rank.two, Suit.clubs)] : openingCards,
        finished: acted, surrendered: false, doubled: false,
        total: 19, wagerUnits: 5),
      if (split) const HandView('you-h2', openingCards,
        finished: false, surrendered: false, doubled: false,
        total: 19, wagerUnits: 5),
    ]),
    const SeatView('bot1', [HandView('bot1-h1', openingCards,
      finished: true, surrendered: false, doubled: false,
      total: 18, wagerUnits: 5)]),
  ],
  dealerCards: const [],
  hiddenDealerCardCount: 1,
  activePlayerId: 'you',
  availableActions: const {},
  sideBetSettlementPending: false,
  contributionPerMemberUnits: 0,
  settledSideBets: showResults ? const {
    'you': SideBetResultView(5, true),
    'bot1': SideBetResultView(5, false),
  } : const {},
);

void main() {
  testWidgets('early side results appear at both occupied seats', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: true), viewerId: 'you',
      participantPositions: const {'bot1': 3},
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('side-result-bot1')), findsOneWidget);
  });

  testWidgets('no side outcome labels before side settlement', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: false), viewerId: 'you',
      participantPositions: const {'bot1': 3},
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsNothing);
    expect(find.byKey(const ValueKey('side-result-bot1')), findsNothing);
  });

  testWidgets('standing dismisses local side notice but not AI notice', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: true, acted: true), viewerId: 'you',
      participantPositions: const {'bot1': 3},
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsNothing);
    expect(find.byKey(const ValueKey('side-result-bot1')), findsOneWidget);
  });

  testWidgets('hitting dismisses local side notice', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: true, hit: true), viewerId: 'you',
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsNothing);
  });

  testWidgets('splitting dismisses local side notice', (tester) async {
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: tableView(showResults: true, split: true), viewerId: 'you',
    )));
    expect(find.byKey(const ValueKey('local-side-result')), findsNothing);
  });
}
