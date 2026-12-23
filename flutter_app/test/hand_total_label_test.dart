import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danjays_blackjack_app/widgets/hand_total_label.dart';

void main() {
  final cards = [
    const CardFace(Rank.ace, Suit.spades),
    const CardFace(Rank.king, Suit.hearts),
  ];

  test('natural 21 gets Blackjack label', () {
    final hand = HandView('h1', cards, finished: false,
      surrendered: false, doubled: false, total: 21,
      isSoft: true, isNatural: true);
    expect(handTotalLabel(hand), 'BLACKJACK!');
  });

  test('split 21 is not incorrectly called blackjack', () {
    final hand = HandView('h1', cards, finished: true,
      surrendered: false, doubled: false, total: 21,
      isSoft: true);
    expect(handTotalLabel(hand), '21!');
  });

  test('soft 17 retains soft description', () {
    final hand = HandView('h1', cards, finished: false,
      surrendered: false, doubled: false, total: 17, isSoft: true);
    expect(handTotalLabel(hand), 'Total: 17 (soft)');
  });
}
