import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('face-up ace of hearts displays rank and suit', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: BlackjackCardWidget.face(CardFace(Rank.ace, Suit.hearts)),
      ),
    ));
    expect(find.text('A'), findsOneWidget);
    expect(find.text('♥'), findsOneWidget);
    expect(find.bySemanticsLabel('ace of hearts'), findsOneWidget);
  });

  testWidgets('face-down card never displays a rank or suit', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: BlackjackCardWidget.back()),
    ));
    expect(find.bySemanticsLabel('Face-down card'), findsOneWidget);
    expect(find.text('A'), findsNothing);
    expect(find.text('♥'), findsNothing);
  });

  test('all ranks and suits have display labels', () {
    for (final rank in Rank.values) {
      expect(BlackjackCardWidget.rankLabel(rank), isNotEmpty);
    }
    for (final suit in Suit.values) {
      expect(BlackjackCardWidget.suitSymbol(suit), isNotEmpty);
    }
  });

  testWidgets('compact card renders without layout errors', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: BlackjackCardWidget.face(
          CardFace(Rank.ten, Suit.spades),
          compact: true,
        ),
      ),
    ));
    expect(find.text('10'), findsOneWidget);
    expect(find.text('♠'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
