import 'package:danjays_blackjack_app/widgets/dealer_felt_area.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dealer area keeps the same height before, during and after a hand', (tester) async {
    Widget scene(List<CardFace> cards, {int hidden = 0, int? total}) =>
      MaterialApp(home: Scaffold(body: Column(children: [
        DealerFeltArea(cards: cards, hiddenCount: hidden, finalTotal: total),
        const Text('Crescent begins here', key: ValueKey('crescent-marker')),
      ])));

    await tester.pumpWidget(scene([]));
    final before = tester.getTopLeft(find.byKey(const ValueKey('crescent-marker')));
    await tester.pumpWidget(scene([const CardFace(Rank.ace, Suit.spades)], hidden: 1));
    final during = tester.getTopLeft(find.byKey(const ValueKey('crescent-marker')));
    await tester.pumpWidget(scene([
      const CardFace(Rank.ace, Suit.spades),
      const CardFace(Rank.two, Suit.hearts),
      const CardFace(Rank.five, Suit.clubs),
    ], total: 18));
    final after = tester.getTopLeft(find.byKey(const ValueKey('crescent-marker')));
    expect(during, before);
    expect(after, before);
    expect(tester.getSize(find.byKey(const ValueKey('dealer-felt-area'))).height,
      DealerFeltArea.fixedHeight);
    expect(tester.takeException(), isNull);
  });
}
