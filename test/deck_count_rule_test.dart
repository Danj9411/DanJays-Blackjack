import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

void main() {
  test('one deck is permitted for one or two player seats', () {
    final shoe = Shoe(1);
    expect(
      () => BlackjackRound(shoe, [RoundSeat('a'), RoundSeat('b')],
          config: const RulesConfig(decks: 1)),
      returnsNormally,
    );
  });

  test('one deck is rejected for three player seats', () {
    final shoe = Shoe(1);
    expect(
      () => BlackjackRound(shoe, [RoundSeat('a'), RoundSeat('b'), RoundSeat('c')],
          config: const RulesConfig(decks: 1)),
      throwsArgumentError,
    );
  });

  test('two decks are permitted for three player seats', () {
    final shoe = Shoe(2);
    expect(
      () => BlackjackRound(shoe, [RoundSeat('a'), RoundSeat('b'), RoundSeat('c')],
          config: const RulesConfig(decks: 2)),
      returnsNormally,
    );
  });
}
