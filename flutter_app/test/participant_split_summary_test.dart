import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('four settled AI split hands fit narrow fan and share net', (tester) async {
    const cardsByHand = [
      [CardFace(Rank.eight, Suit.hearts), CardFace(Rank.three, Suit.spades)],
      [CardFace(Rank.eight, Suit.hearts), CardFace(Rank.four, Suit.spades)],
      [CardFace(Rank.eight, Suit.hearts), CardFace(Rank.five, Suit.spades)],
      [CardFace(Rank.eight, Suit.hearts), CardFace(Rank.six, Suit.spades)],
    ];
    final hands = List.generate(4, (i) => HandView('ai-h$i',
      cardsByHand[i],
      finished: true, surrendered: false, doubled: false,
      total: 11 + i, wagerUnits: 5,
      settledOutcome: i.isEven ? WagerOutcome.win : WagerOutcome.loss,
      netResultUnits: i.isEven ? 5 : -5));
    final view = TableView(
      phase: SessionPhase.roundSettled, roundNumber: 1,
      potUnits: 100, reserveUnits: 20, viewerBalanceUnits: 100,
      viewerMainBetUnits: 5, viewerSideBetUnits: null, viewerReady: true,
      bettingPlayers: const [], readyPlayers: const [],
      seats: [SeatView('ai', hands)], dealerCards: const [],
      hiddenDealerCardCount: 0, activePlayerId: null,
      availableActions: const {}, sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: 'you', participantPositions: const {'ai': 3})));
    final fan = find.byKey(const ValueKey('participant-stack-fan-ai'));
    expect(fan, findsOneWidget);
    expect(tester.getSize(fan).width, 160);
    final stack = tester.widget<Stack>(find.descendant(
      of: fan, matching: find.byType(Stack)).first);
    expect(stack.children.map((child) => (child as Positioned).left),
      [0, 32, 64, 96]);
    for (var i = 0; i < 4; i++) {
      expect(find.text('${11 + i}'), findsOneWidget);
      expect(tester.widget<BlackjackCardRow>(find.byKey(
        ValueKey('participant-cards-ai-h$i'))).collapsed, isTrue);
    }
    expect(find.textContaining('Total:'), findsNothing);
    expect(find.text('\$0.00'), findsOneWidget);
    expect(find.textContaining('Net:'), findsNothing);
    expect(find.byKey(const ValueKey('participant-combined-net-ai')), findsOneWidget);
    expect(find.byKey(const ValueKey('settled-hand-result')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
