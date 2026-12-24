import 'package:danjays_blackjack_app/widgets/dealer_felt_area.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('two-card dealer 21 displays Blackjack', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DealerFeltArea(
      cards: [CardFace(Rank.ten, Suit.spades), CardFace(Rank.ace, Suit.hearts)],
      finalTotal: 21, finalSoft: true,
    ))));
    expect(find.text('Dealer Blackjack!'), findsOneWidget);
    expect(find.textContaining('(soft)'), findsNothing);
  });

  testWidgets('three-card dealer 21 is not called Blackjack', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DealerFeltArea(
      cards: [CardFace(Rank.ace, Suit.spades), CardFace(Rank.five, Suit.hearts),
        CardFace(Rank.five, Suit.clubs)],
      finalTotal: 21, finalSoft: true,
    ))));
    expect(find.text('Dealer total: 21'), findsOneWidget);
    expect(find.text('Dealer Blackjack!'), findsNothing);
    expect(find.textContaining('(soft)'), findsNothing);
  });

  testWidgets('other soft totals keep the soft label', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DealerFeltArea(
      cards: [CardFace(Rank.ace, Suit.spades), CardFace(Rank.six, Suit.hearts)],
      finalTotal: 17, finalSoft: true,
    ))));
    expect(find.text('Dealer total: 17 (soft)'), findsOneWidget);
  });
}
