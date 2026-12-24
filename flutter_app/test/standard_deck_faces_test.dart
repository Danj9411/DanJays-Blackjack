import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playing_cards/playing_cards.dart' as deck;

void main() {
  testWidgets('every standard card maps to its correct artwork identity', (tester) async {
    var rendered = 0;
    for (final suit in Suit.values) {
      for (final rank in Rank.values) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
          child: BlackjackCardWidget.face(CardFace(rank, suit), compact: true),
        ))));
        final widget = tester.widget<deck.PlayingCardView>(
          find.byType(deck.PlayingCardView));
        expect(widget.card.suit, BlackjackCardWidget.deckSuit(suit));
        expect(widget.card.value, BlackjackCardWidget.deckValue(rank));
        expect(widget.showBack, isFalse);
        expect(find.bySemanticsLabel('${rank.name} of ${suit.name}'), findsOneWidget);
        expect(tester.takeException(), isNull);
        rendered++;
      }
    }
    expect(rendered, 52);
  });
}
