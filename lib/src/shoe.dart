import 'dart:math';
import 'card.dart';

/// Owns undealt cards and discards. Cards in play are held by the round.
class Shoe {
  final List<PlayingCard> _draw = [];
  final List<PlayingCard> _discard = [];
  final Random _random;

  Shoe(int decks, {Random? random}) : _random = random ?? Random.secure() {
    if (decks < 1) throw ArgumentError.value(decks, 'decks');
    var id = 0;
    for (var d = 0; d < decks; d++) {
      for (final suit in Suit.values) {
        for (final rank in Rank.values) {
          _draw.add(PlayingCard(id++, rank, suit));
        }
      }
    }
    _shuffle();
  }

  /// First card in [dealOrder] will be drawn first. Useful for repeatable tests.
  Shoe.ordered(List<PlayingCard> dealOrder)
      : _random = Random(1) {
    if (dealOrder.map((c) => c.id).toSet().length != dealOrder.length) {
      throw ArgumentError('Duplicate card IDs');
    }
    _draw.addAll(dealOrder.reversed);
  }

  int get remaining => _draw.length;
  int get discarded => _discard.length;

  void _shuffle() {
    for (var i = _draw.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final temp = _draw[i];
      _draw[i] = _draw[j];
      _draw[j] = temp;
    }
  }

  PlayingCard draw() {
    if (_draw.isEmpty) {
      if (_discard.isEmpty) {
        throw StateError('Shoe exhausted with no discards available');
      }
      _draw.addAll(_discard);
      _discard.clear();
      _shuffle();
    }
    return _draw.removeLast();
  }

  void collectDiscards(Iterable<PlayingCard> cards) => _discard.addAll(cards);

  void reshuffleAtBoundary() {
    _draw.addAll(_discard);
    _discard.clear();
    _shuffle();
  }
}
