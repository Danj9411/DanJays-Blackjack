import 'dart:math';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

String cardType(PlayingCard card) => '${card.rank.name}:${card.suit.name}';

void expectValidComposition(Iterable<PlayingCard> cards, int decks) {
  final all = cards.toList();
  expect(all, hasLength(52 * decks));
  expect(all.map((card) => card.id).toSet(), hasLength(52 * decks),
      reason: 'Every physical card must have a unique ID.');

  final counts = <String, int>{};
  for (final card in all) {
    counts.update(cardType(card), (count) => count + 1, ifAbsent: () => 1);
  }
  expect(counts, hasLength(52));
  for (final suit in Suit.values) {
    for (final rank in Rank.values) {
      expect(counts['${rank.name}:${suit.name}'], decks,
          reason: 'Exactly one $rank of $suit per deck is required.');
    }
  }
}

List<PlayingCard> drain(Shoe shoe) =>
    List.generate(shoe.remaining, (_) => shoe.draw());

void main() {
  group('shoe composition', () {
    for (final decks in [1, 2, 4, 6, 8]) {
      test('$decks deck shoe has the correct card multiplicities and IDs', () {
        final shoe = Shoe(decks, random: Random(100 + decks));
        expect(shoe.configuredDecks, decks);
        expect(shoe.remaining, 52 * decks);
        expect(shoe.discarded, 0);
        final cards = drain(shoe);
        expectValidComposition(cards, decks);
        expect(shoe.remaining, 0);
        expect(() => shoe.draw(), throwsStateError);
      });
    }

    test('different shuffle seeds preserve composition', () {
      for (final seed in [0, 1, 17, 999]) {
        final shoe = Shoe(2, random: Random(seed));
        expectValidComposition(drain(shoe), 2);
      }
    });

    test('invalid deck counts are rejected', () {
      expect(() => Shoe(0), throwsArgumentError);
      expect(() => Shoe(-1), throwsArgumentError);
    });
  });

  group('drawing and discards', () {
    test('drawing changes remaining count without changing identity', () {
      final shoe = Shoe(2, random: Random(7));
      final first = shoe.drawMany(5);
      expect(first, hasLength(5));
      expect(shoe.remaining, 99);
      expect(shoe.discarded, 0);
      final rest = drain(shoe);
      expectValidComposition([...first, ...rest], 2);
    });

    test('preflight rejects insufficient draw without consuming cards', () {
      final shoe = Shoe(1, random: Random(3));
      expect(() => shoe.drawMany(53), throwsStateError);
      expect(shoe.remaining, 52);
      expect(shoe.discarded, 0);
      expect(() => shoe.ensureAvailable(-1), throwsArgumentError);
      expect(shoe.remaining, 52);
    });

    test('boundary reshuffle preserves every physical card exactly once', () {
      final shoe = Shoe(2, random: Random(9));
      final used = shoe.drawMany(30);
      shoe.collectDiscards(used);
      expect(shoe.remaining, 74);
      expect(shoe.discarded, 30);
      shoe.reshuffleAtBoundary();
      expect(shoe.remaining, 104);
      expect(shoe.discarded, 0);
      expectValidComposition(drain(shoe), 2);
    });

    test('exhausted draw pile automatically recycles only discarded cards', () {
      final shoe = Shoe(1, random: Random(11));
      final original = drain(shoe);
      final discarded = original.take(13).toList();
      final stillInPlay = original.skip(13).map((card) => card.id).toSet();
      shoe.collectDiscards(discarded);
      expect(shoe.remaining, 0);
      expect(shoe.discarded, 13);
      final recycled = shoe.drawMany(13);
      expect(recycled.map((card) => card.id).toSet(),
          discarded.map((card) => card.id).toSet());
      expect(recycled.map((card) => card.id).toSet().intersection(stillInPlay),
          isEmpty);
      expect(shoe.remaining, 0);
      expect(shoe.discarded, 0);
      expect(() => shoe.draw(), throwsStateError);
    });

    test('ordered test shoe rejects duplicate physical card IDs', () {
      expect(
        () => Shoe.ordered([
          const PlayingCard(5, Rank.ace, Suit.spades),
          const PlayingCard(5, Rank.king, Suit.hearts),
        ]),
        throwsArgumentError,
      );
    });
  });
}
