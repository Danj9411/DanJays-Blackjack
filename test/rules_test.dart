import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('ace evaluation soft to hard', () {
    expect(evaluateHand([c(1, Rank.ace), c(2, Rank.six)]).total, 17);
    expect(evaluateHand([c(1, Rank.ace), c(2, Rank.six)]).isSoft, isTrue);
    final hard = evaluateHand([c(1, Rank.ace), c(2, Rank.six), c(3, Rank.king)]);
    expect(hard.total, 17);
    expect(hard.isSoft, isFalse);
  });
  test('dealer stands on soft 17', () {
    expect(dealerShouldHit([c(1, Rank.ace), c(2, Rank.six)]), isFalse);
    expect(dealerShouldHit([c(1, Rank.ten), c(2, Rank.six)]), isTrue);
  });
  test('natural blackjack excludes split hands', () {
    final natural = PlayerHand('a', cards: [c(1, Rank.ace), c(2, Rank.king)]);
    final split = PlayerHand('b', isSplitHand: true, cards: [c(3, Rank.ace), c(4, Rank.king)]);
    expect(natural.isNatural, isTrue);
    expect(split.isNatural, isFalse);
    expect(compareHand(split, [c(5, Rank.nine), c(6, Rank.ten)]), HandOutcome.win);
  });
  test('dealer natural pushes only player natural', () {
    final player = PlayerHand('a', cards: [c(1, Rank.ace), c(2, Rank.ten)]);
    expect(compareHand(player, [c(3, Rank.ace), c(4, Rank.queen)]), HandOutcome.push);
  });
  test('split requires equal values and room for more hands', () {
    final h = PlayerHand('a', cards: [c(1, Rank.eight), c(2, Rank.eight)]);
    expect(legalActions(h, handCount: 1, availableAdditionalStakeUnits: 1).contains(PlayerAction.split), isTrue);
    expect(legalActions(h, handCount: 4, availableAdditionalStakeUnits: 1).contains(PlayerAction.split), isFalse);
    expect(legalActions(h, handCount: 1, availableAdditionalStakeUnits: 0).contains(PlayerAction.doubleDown), isFalse);
  });
  test('initial deal is one card per seat then dealer, twice', () {
    final cards = [for (var i=0;i<8;i++) c(i, Rank.values[i])];
    final r = BlackjackRound(Shoe.ordered(cards), [RoundSeat('a'), RoundSeat('b'), RoundSeat('c')]);
    r.start();
    expect(r.seats[0].hands.first.cards.map((x) => x.id), [0,4]);
    expect(r.seats[1].hands.first.cards.map((x) => x.id), [1,5]);
    expect(r.dealerCards.map((x) => x.id), [3,7]);
    expect(r.publicDealerCards.length, 1);
    expect(r.visibleCards.any((x) => x.id == 7), isFalse);
  });
  test('dealer natural immediately resolves and reveals hole', () {
    final r = BlackjackRound(Shoe.ordered([
      c(1, Rank.five), c(2, Rank.ace), c(3, Rank.six), c(4, Rank.king),
    ]), [RoundSeat('a')]);
    r.start();
    expect(r.phase, RoundPhase.finished);
    expect(r.publicDealerCards.length, 2);
    expect(r.outcomes()['a'], [HandOutcome.loss]);
  });
  test('split creates two hands and consumes one stake unit', () {
    final r = BlackjackRound(Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.five), c(3, Rank.eight), c(4, Rank.nine),
      c(5, Rank.three), c(6, Rank.four),
    ]), [RoundSeat('a', additionalStakeUnits: 1)]);
    r.start();
    r.act('a', PlayerAction.split);
    expect(r.seats.first.hands.length, 2);
    expect(r.seats.first.additionalStakeUnits, 0);
    expect(r.seats.first.hands.every((h) => h.isSplitHand), isTrue);
  });
  test('discard collection is idempotency-protected', () {
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.queen), c(4, Rank.ace),
    ]);
    final r = BlackjackRound(shoe, [RoundSeat('a')]);
    r.start();
    expect(r.phase, RoundPhase.finished);
    r.collectDiscards();
    expect(shoe.discarded, 4);
    expect(() => r.collectDiscards(), throwsStateError);
  });
}
