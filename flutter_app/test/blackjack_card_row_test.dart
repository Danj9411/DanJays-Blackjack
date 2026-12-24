import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('empty card row shows no cards dealt', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: BlackjackCardRow(cards: <CardFace>[])),
    ));
    expect(find.text('No cards dealt'), findsOneWidget);
  });

  testWidgets('public cards and hidden count render separately', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: BlackjackCardRow(
        cards: <CardFace>[CardFace(Rank.ace, Suit.spades)],
        hiddenCount: 2,
      ),
    )));
    expect(find.byType(BlackjackCardWidget), findsNWidgets(3));
    expect(find.bySemanticsLabel('ace of spades'), findsOneWidget);
    expect(find.bySemanticsLabel('Face-down card'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
