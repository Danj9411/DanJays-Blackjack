import 'card.dart';
import 'hand.dart';

enum PlayerAction { hit, stand, doubleDown, split, surrender }
enum HandOutcome { blackjack, win, loss, push, surrender }

bool dealerShouldHit(List<PlayingCard> cards, {bool hitSoft17 = false}) {
  final value = evaluateHand(cards);
  return value.total < 17 || (hitSoft17 && value.total == 17 && value.isSoft);
}

Set<PlayerAction> legalActions(PlayerHand hand, {
  required int handCount,
  required int availableAdditionalStakeUnits,
  int maxHands = 4,
}) {
  // A natural 21 is a player decision, not an automatic stand.
  // Other hands reaching 21 after drawing still finish automatically.
  if (hand.finished || hand.isBust ||
      (hand.value.total == 21 && !hand.isNatural)) return {};
  final actions = <PlayerAction>{PlayerAction.hit, PlayerAction.stand};
  if (hand.cards.length == 2) {
    actions.add(PlayerAction.surrender);
    if (availableAdditionalStakeUnits >= 1) {
      actions.add(PlayerAction.doubleDown);
      if (handCount < maxHands && hand.cards[0].value == hand.cards[1].value) {
        actions.add(PlayerAction.split);
      }
    }
  }
  return actions;
}

HandOutcome compareHand(PlayerHand hand, List<PlayingCard> dealer) {
  if (hand.surrendered) {
    return HandOutcome.surrender;
  }
  if (hand.isBust) {
    return HandOutcome.loss;
  }
  final dealerValue = evaluateHand(dealer);
  final dealerNatural = dealer.length == 2 && dealerValue.total == 21;
  if (dealerNatural) return hand.isNatural ? HandOutcome.push : HandOutcome.loss;
  if (hand.isNatural) return HandOutcome.blackjack;
  if (dealerValue.isBust || hand.value.total > dealerValue.total) return HandOutcome.win;
  if (hand.value.total == dealerValue.total) return HandOutcome.push;
  return HandOutcome.loss;
}
