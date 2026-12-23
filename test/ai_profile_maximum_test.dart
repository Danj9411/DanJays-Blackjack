import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('AI wager is capped by table maximum', () {
    const profile = AiBettingProfile(mainBetMultiplier: 5);
    expect(profile.mainWager(5, 100, maximumUnits: 15), 15);
  });

  test('AI falls back to table minimum when bankroll cannot cover preference', () {
    const profile = AiBettingProfile(mainBetMultiplier: 5);
    expect(profile.mainWager(5, 10, maximumUnits: 25), 5);
  });

  test('AI rejects impossible maximum below minimum', () {
    const profile = AiBettingProfile();
    expect(() => profile.mainWager(5, 100, maximumUnits: 4), throwsStateError);
  });
}
