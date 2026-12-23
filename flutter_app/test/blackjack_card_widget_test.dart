import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playing_cards/playing_cards.dart' as deck;

void main() {
  testWidgets('ace of hearts renders with the correct public card identity', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: BlackjackCardWidget.face(CardFace(Rank.ace, Suit.hearts)),
    )));
    expect(find.bySemanticsLabel('ace of hearts'), findsOneWidget);
    expect(find.byType(deck.PlayingCardView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('face-down card never exposes rank or suit', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: BlackjackCardWidget.back(),
    )));
    expect(find.bySemanticsLabel('Face-down card'), findsOneWidget);
    expect(find.bySemanticsLabel('ace of spades'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('all 52 rank and suit combinations map to distinct deck cards', () {
    final mapped = <String>{};
    for (final rank in Rank.values) {
      for (final suit in Suit.values) {
        final value = BlackjackCardWidget.deckValue(rank);
        final mappedSuit = BlackjackCardWidget.deckSuit(suit);
        mapped.add('${mappedSuit.name}:${value.name}');
      }
    }
    expect(mapped.length, 52);
    expect(BlackjackCardWidget.deckValue(Rank.ace), deck.CardValue.ace);
    expect(BlackjackCardWidget.deckSuit(Suit.hearts), deck.Suit.hearts);
  });

  testWidgets('compact cards are larger and have restrained corners', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: BlackjackCardWidget.face(CardFace(Rank.ten, Suit.spades), compact: true),
    )));
    expect(find.bySemanticsLabel('ten of spades'), findsOneWidget);
    final view = tester.widget<deck.PlayingCardView>(find.byType(deck.PlayingCardView));
    expect(view.shape, isA<RoundedRectangleBorder>());
    final shape = view.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(3));
    expect(BlackjackCardWidget.compactWidth, 64);
    expect(BlackjackCardWidget.compactHeight, 92);
    expect(tester.takeException(), isNull);
  });
}
