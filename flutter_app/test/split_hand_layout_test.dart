import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('split hands appear side by side with the active hand identified', (tester) async {
    // Synthetic public projection used only for layout testing.
    const first = HandView('hand-a', [CardFace(Rank.eight, Suit.hearts)],
        finished: false, surrendered: false, doubled: false);
    const second = HandView('hand-b', [CardFace(Rank.eight, Suit.spades)],
        finished: false, surrendered: false, doubled: false);
    const view = TableView(
      phase: SessionPhase.playerTurns,
      roundNumber: 1,
      potUnits: 20,
      reserveUnits: 20,
      viewerBalanceUnits: 100,
      viewerMainBetUnits: 5,
      viewerSideBetUnits: null,
      viewerReady: false,
      bettingPlayers: [],
      readyPlayers: [],
      seats: [SeatView('you', [first, second])],
      dealerCards: [],
      hiddenDealerCardCount: 0,
      activePlayerId: 'you',
      availableActions: {PlayerAction.hit},
      sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.pumpWidget(const MaterialApp(
      home: BlackjackTableScreen(view: view, viewerId: 'you', activeHandId: 'hand-b'),
    ));
    expect(find.text('Hand 1'), findsOneWidget);
    expect(find.text('Hand 2'), findsOneWidget);
    final a = tester.getTopLeft(find.byKey(const ValueKey('hand-hand-a')));
    final b = tester.getTopLeft(find.byKey(const ValueKey('hand-hand-b')));
    expect(b.dx, greaterThan(a.dx));
    expect((a.dy - b.dy).abs(), lessThan(2));

    // Active hand is now identified by bold text and a gold underline,
    // not a wide 'YOUR TURN' label that shrinks the playing cards.
    final firstLabel = tester.widget<Text>(find.descendant(
      of: find.byKey(const ValueKey('hand-hand-a')),
      matching: find.text('Hand 1')));
    final secondLabel = tester.widget<Text>(find.descendant(
      of: find.byKey(const ValueKey('hand-hand-b')),
      matching: find.text('Hand 2')));
    expect(firstLabel.style?.fontWeight, FontWeight.normal);
    expect(secondLabel.style?.fontWeight, FontWeight.bold);
    final activeUnderline = tester.widget<DecoratedBox>(find.descendant(
      of: find.byKey(const ValueKey('hand-hand-b')),
      matching: find.byType(DecoratedBox)).first);
    final inactiveUnderline = tester.widget<DecoratedBox>(find.descendant(
      of: find.byKey(const ValueKey('hand-hand-a')),
      matching: find.byType(DecoratedBox)).first);
    final activeBorder = (activeUnderline.decoration as BoxDecoration).border! as Border;
    final inactiveBorder = (inactiveUnderline.decoration as BoxDecoration).border! as Border;
    expect(activeBorder.bottom.color.alpha, greaterThan(0));
    expect(inactiveBorder.bottom.color.alpha, 0);
  });
}
