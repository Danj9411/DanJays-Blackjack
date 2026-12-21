import 'card.dart';

class HandValue {
  final int total;
  final bool isSoft;
  const HandValue(this.total, this.isSoft);
  bool get isBust => total > 21;
}

HandValue evaluateHand(Iterable<PlayingCard> cards) {
  var total = 0;
  var softAces = 0;
  for (final card in cards) {
    total += card.value;
    if (card.rank == Rank.ace) softAces++;
  }
  while (total > 21 && softAces > 0) {
    total -= 10;
    softAces--;
  }
  return HandValue(total, softAces > 0);
}

class PlayerHand {
  final String id;
  final List<PlayingCard> cards;
  final bool isSplitHand;
  bool finished = false;
  bool surrendered = false;
  bool doubled = false;

  PlayerHand(this.id, {this.isSplitHand = false, Iterable<PlayingCard> cards = const []})
      : cards = List.of(cards);

  HandValue get value => evaluateHand(cards);
  bool get isNatural => !isSplitHand && cards.length == 2 && value.total == 21;
  bool get isBust => value.isBust;
}
