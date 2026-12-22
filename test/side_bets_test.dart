import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/card.dart';
import 'package:danjays_blackjack_core/src/side_bets.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  final rule = ThreeCardCombinationSideBet();

  test('same suit wins even without consecutive ranks', () {
    expect(rule.payoutUnits(20, [
      c(1, Rank.two, Suit.hearts), c(2, Rank.seven, Suit.hearts),
    ], c(3, Rank.king, Suit.hearts)), 200);
  });

  test('three ranks match across distinct suits', () {
    expect(rule.wins([
      c(1, Rank.five, Suit.clubs), c(2, Rank.five, Suit.hearts),
    ], c(3, Rank.five, Suit.spades)), isTrue);
  });

  test('ordinary straight wins regardless of order or suit', () {
    expect(rule.wins([
      c(1, Rank.seven, Suit.clubs), c(2, Rank.five, Suit.diamonds),
    ], c(3, Rank.six, Suit.hearts)), isTrue);
  });

  test('ace can be low or high, but cannot wrap', () {
    expect(rule.wins([
      c(1, Rank.ace, Suit.clubs), c(2, Rank.two, Suit.diamonds),
    ], c(3, Rank.three, Suit.hearts)), isTrue);
    expect(rule.wins([
      c(4, Rank.queen, Suit.clubs), c(5, Rank.ace, Suit.diamonds),
    ], c(6, Rank.king, Suit.hearts)), isTrue);
    expect(rule.wins([
      c(7, Rank.king, Suit.clubs), c(8, Rank.ace, Suit.diamonds),
    ], c(9, Rank.two, Suit.hearts)), isFalse);
  });

  test('nonmatching cards lose their side-bet stake', () {
    expect(rule.payoutUnits(20, [
      c(1, Rank.two, Suit.clubs), c(2, Rank.seven, Suit.diamonds),
    ], c(3, Rank.king, Suit.hearts)), 0);
  });

  test('card identity is validated and inputs remain unchanged', () {
    final cards = [
      c(1, Rank.two, Suit.clubs), c(2, Rank.three, Suit.diamonds),
    ];
    final upcard = c(3, Rank.four, Suit.hearts);
    expect(rule.wins(cards, upcard), isTrue);
    expect(cards.map((c) => c.id).toList(), [1, 2]);
    expect(() => rule.wins(cards, cards.first), throwsArgumentError);
    expect(() => rule.wins([cards.first], upcard), throwsArgumentError);
    expect(() => rule.payoutUnits(0, cards, upcard), throwsArgumentError);
  });

  test('first release catalog contains only the original side bet', () {
    final catalog = SideBetCatalog.firstRelease();
    expect(catalog.ids, {'threeCardCombination'});
    expect(catalog.rule('threeCardCombination').profitMultiplier, 9);
    expect(() => catalog.rule('perfectPairs'), throwsArgumentError);
  });
}
