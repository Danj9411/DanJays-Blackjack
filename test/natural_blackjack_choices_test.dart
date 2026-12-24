import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

void main() {
  PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.spades);

  test('natural blackjack offers actions instead of auto-completing', () {
    final hand = PlayerHand('p-h1', cards: [
      card(1, Rank.ace), card(2, Rank.king),
    ]);
    expect(hand.isNatural, isTrue);
    expect(legalActions(hand, handCount: 1,
      availableAdditionalStakeUnits: 1), containsAll([
        PlayerAction.hit, PlayerAction.stand,
        PlayerAction.doubleDown, PlayerAction.surrender,
      ]));
    expect(hand.finished, isFalse);
  });

  test('natural blackjack remains a blackjack on stand', () {
    final hand = PlayerHand('p-h1', cards: [
      card(1, Rank.ace), card(2, Rank.ten),
    ])..finished = true;
    expect(compareHand(hand, [card(3, Rank.king), card(4, Rank.nine)]),
      HandOutcome.blackjack);
  });

  test('hitting or doubling forfeits natural blackjack classification', () {
    final hand = PlayerHand('p-h1', cards: [
      card(1, Rank.ace), card(2, Rank.king),
    ]);
    hand.cards.add(card(3, Rank.two));
    expect(hand.isNatural, isFalse);
    expect(compareHand(hand, [card(4, Rank.king), card(5, Rank.nine)]),
      HandOutcome.loss);
  });

  test('21 reached after a hit on an unsplit hand finishes', () {
    final hand = PlayerHand('p-h1', cards: [
      card(1, Rank.seven), card(2, Rank.five), card(3, Rank.nine),
    ]);
    expect(hand.value.total, 21);
    expect(legalActions(hand, handCount: 1,
      availableAdditionalStakeUnits: 1), isEmpty);
  });

  test('split ace and ten is not natural but can hit stand or double', () {
    final hand = PlayerHand('p-h1', isSplitHand: true, cards: [
      card(1, Rank.ace), card(2, Rank.king),
    ]);
    expect(hand.isNatural, isFalse);
    expect(legalActions(hand, handCount: 2,
      availableAdditionalStakeUnits: 1), containsAll([
        PlayerAction.hit, PlayerAction.stand,
        PlayerAction.doubleDown, PlayerAction.surrender,
      ]));
    expect(compareHand(hand, [card(3, Rank.king), card(4, Rank.nine)]),
      HandOutcome.win);
  });
}
