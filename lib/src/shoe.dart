import 'dart:math';
import 'card.dart';

/// Owns undealt cards and discards. Cards in play are held by the round.
class Shoe {
  final List<PlayingCard> _draw = [];
  final List<PlayingCard> _discard = [];
  final Random _random;

  /// Null for deterministic test shoes, which contain arbitrary card sequences.
  final int? configuredDecks;

  Shoe(int decks, {Random? random})
      : configuredDecks = decks,
        _random = random ?? Random.secure() {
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
      : configuredDecks = null,
        _random = Random(1) {
    if (dealOrder.map((c) => c.id).toSet().length != dealOrder.length) {
      throw ArgumentError('Duplicate card IDs');
    }
    _draw.addAll(dealOrder.reversed);
  }

  int get remaining => _draw.length;
  int get discarded => _discard.length;

  /// Reject a draw request before any cards are removed when insufficient
  /// undealt/discarded cards exist. Cards currently in hands are not counted.
  void ensureAvailable(int count) {
    if (count < 0) throw ArgumentError.value(count, 'count');
    if (_draw.length + _discard.length < count) {
      throw StateError('Shoe cannot supply $count cards');
    }
  }

  /// Preflights the entire request before drawing its first card.
  List<PlayingCard> drawMany(int count) {
    ensureAvailable(count);
    return List.generate(count, (_) => draw(), growable: false);
  }

  /// Run a synchronous draw operation atomically. If it throws, restore both
  /// piles, including the original order before any automatic reshuffle.
  /// Callers must not publish drawn cards until this operation succeeds.
  T transaction<T>(T Function() operation) {
    final drawBefore = List<PlayingCard>.of(_draw);
    final discardBefore = List<PlayingCard>.of(_discard);
    try {
      return operation();
    } catch (_) {
      _draw..clear()..addAll(drawBefore);
      _discard..clear()..addAll(discardBefore);
      rethrow;
    }
  }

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
