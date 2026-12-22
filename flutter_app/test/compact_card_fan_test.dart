import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('compact cards overlap horizontally without wrapping', (tester) async {
    final cards = List<CardFace>.filled(7,
      const CardFace(rank: Rank.two, suit: Suit.spades));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: BlackjackCardRow(cards: cards, compact: true),
    ))));
    final fan = find.byKey(const ValueKey('compact-card-fan'));
    expect(fan, findsOneWidget);
    expect(tester.getSize(fan).height, 80);
    expect(tester.getSize(fan).width, 260);
    expect(tester.takeException(), isNull);
  });
}
