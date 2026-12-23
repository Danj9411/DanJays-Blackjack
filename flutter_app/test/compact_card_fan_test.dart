import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seven cards fan up toward dealer with limited horizontal growth', (tester) async {
    final cards = List<CardFace>.filled(7,
      const CardFace(Rank.two, Suit.spades));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: BlackjackCardRow(cards: cards, compact: true),
    ))));
    final fan = find.byKey(const ValueKey('compact-card-fan'));
    expect(fan, findsOneWidget);
    expect(tester.getSize(fan).height, BlackjackCardWidget.compactHeight + 6 * 17);
    expect(tester.getSize(fan).width, BlackjackCardWidget.compactWidth + 6 * 20);
    expect(tester.takeException(), isNull);
  });
}
