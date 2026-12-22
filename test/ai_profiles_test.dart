import 'dart:math';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('betting profile chooses stake without exceeding bankroll', () {
    const profile = AiBettingProfile(mainBetMultiplier: 3, placeSideBet: true);
    expect(profile.mainWager(5, 100), 15);
    expect(profile.mainWager(5, 10), 5);
    expect(profile.sideWager(5, 5), 5);
    expect(profile.sideWager(5, 4), isNull);
    expect(() => profile.mainWager(5, 4), throwsStateError);
  });

  test('names are unique until exhausted and then use fallback', () {
    final names = AiNamePool(['Ada', 'Bea', 'Ada', ''], random: Random(7));
    final first = names.next('Bot 1');
    final second = names.next('Bot 2');
    expect({first, second}, {'Ada', 'Bea'});
    expect(names.next('Bot 3'), 'Bot 3');
  });
}
