import 'package:danjays_blackjack_app/widgets/dealer_felt_area.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_widget.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dealer cards overlap horizontally with constant height', (tester) async {
    const cards = [CardFace(Rank.two, Suit.spades),
      CardFace(Rank.queen, Suit.hearts), CardFace(Rank.five, Suit.clubs)];
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      DealerFeltArea(cards: cards, hiddenCount: 1))));
    final fan = find.byKey(const ValueKey('dealer-horizontal-fan'));
    expect(fan, findsOneWidget);
    expect(tester.getSize(fan).height, BlackjackCardWidget.compactHeight);
    expect(tester.getSize(fan).width,
      BlackjackCardWidget.compactWidth + 3 * DealerFeltArea.cardStep);
    expect(find.bySemanticsLabel('Face-down card'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('dealer-felt-area'))).height,
      DealerFeltArea.fixedHeight);
    expect(tester.takeException(), isNull);
  });
}
