import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.spades);

void main() {
  test('failed dealer draw preserves hole card, hands and shoe order', () {
    final cards = [
      card(1, Rank.ten), card(2, Rank.two),
      card(3, Rank.eight), card(4, Rank.three),
      card(5, Rank.four),
    ];
    final shoe = Shoe.ordered(cards);
    final round = BlackjackRound(shoe, [RoundSeat('a')]);
    round.start();
    final dealerBefore = round.dealerCards.map((c) => c.id).toList();
    final visibleBefore = round.visibleCards.map((c) => c.id).toList();
    expect(() => round.act('a', PlayerAction.stand), throwsStateError);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.holeCardRevealed, isFalse);
    expect(round.dealerCards.map((c) => c.id), dealerBefore);
    expect(round.visibleCards.map((c) => c.id), visibleBefore);
    expect(round.activeHand!.finished, isFalse);
    expect(shoe.remaining, 1);
    expect(shoe.draw(), same(cards[4]));
  });

  test('shoe transaction restores both piles after automatic reshuffle', () {
    final cards = [card(10, Rank.two), card(11, Rank.three), card(12, Rank.four)];
    final shoe = Shoe.ordered(cards);
    expect(shoe.draw(), same(cards[0]));
    expect(shoe.draw(), same(cards[1]));
    shoe.collectDiscards([cards[0], cards[1]]);
    expect(() => shoe.transaction(() {
      expect(shoe.draw(), same(cards[2]));
      shoe.draw(); // Automatically reshuffles the discard pile.
      shoe.draw();
      shoe.draw(); // Exhausted: must restore both piles.
    }), throwsStateError);
    expect(shoe.remaining, 1);
    expect(shoe.discarded, 2);
    expect(shoe.draw(), same(cards[2]));
    expect(shoe.drawMany(2).map((c) => c.id).toSet(), {10, 11});
  });

  test('successful dealer execution commits staged cards once', () {
    final cards = [
      card(1, Rank.ten), card(2, Rank.six),
      card(3, Rank.eight), card(4, Rank.seven),
      card(5, Rank.four),
    ];
    final shoe = Shoe.ordered(cards);
    final round = BlackjackRound(shoe, [RoundSeat('a')]);
    round.start();
    round.act('a', PlayerAction.stand);
    expect(round.phase, RoundPhase.finished);
    expect(round.holeCardRevealed, isTrue);
    expect(round.dealerCards.map((c) => c.id), [2, 4, 5]);
    expect(round.visibleCards.map((c) => c.id).toSet(), {1, 2, 3, 4, 5});
    expect(shoe.remaining, 0);
    round.collectDiscards();
    expect(shoe.discarded, 5);
    expect(shoe.drawMany(5).map((c) => c.id).toSet(), {1, 2, 3, 4, 5});
  });
}
