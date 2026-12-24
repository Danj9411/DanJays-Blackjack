import 'dart:math';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('original name catalog has 69 unique names and excludes Jun and Junoa', () {
    expect(originalAiNames.length, 69);
    expect(originalAiNames.toSet().length, 69);
    expect(originalAiNames, containsAll(['Darnel', 'Joolya', 'Arakai',
      'Sammich', 'Gabelisk', 'Shelz', 'Krysalis']));
    expect(originalAiNames, isNot(contains('Jyn')));
    expect(originalAiNames, isNot(contains('Junari')));
    expect(originalAiNames, isNot(contains('Junoa')));
  });

  test('all personalities keep main and side bets affordable and capped', () {
    for (final type in AiPersonality.values) {
      final bets = AiPersonalityBets(type, random: Random(17));
      for (final bankroll in [5, 6, 10, 25, 100, 1000]) {
        for (var round = 0; round < 50; round++) {
          final main = bets.mainWager(5, 25, bankroll);
          final side = bets.sideWager(5, 25, bankroll - main) ?? 0;
          expect(main, inInclusiveRange(5, 25));
          expect(side == 0 || side >= 5, isTrue);
          expect(side, lessThanOrEqualTo(25));
          expect(main + side, lessThanOrEqualTo(bankroll));
        }
      }
    }
  });

  test('conservative and BasicHero always wager minimum', () {
    expect(AiPersonalityBets(AiPersonality.conservative).mainWager(5, 25, 100), 5);
    expect(AiPersonalityBets(AiPersonality.basicHero).mainWager(5, 25, 100), 5);
    expect(AiPersonalityBets(AiPersonality.conservative).sideWager(5, 25, 100), isNull);
  });

  test('AI personalities cannot spend less than minimum or exceed bankroll', () {
    for (final type in AiPersonality.values) {
      final bets = AiPersonalityBets(type);
      expect(() => bets.mainWager(5, 25, 4), throwsStateError);
      expect(() => bets.mainWager(5, 4, 100), throwsStateError);
    }
  });

  test('conservative action stands at 12 while balanced hits', () {
    final hand = PlayerHand('test', cards: [
      const PlayingCard(1, Rank.seven, Suit.clubs),
      const PlayingCard(2, Rank.five, Suit.hearts),
    ]);
    const dealer = PlayingCard(3, Rank.ten, Suit.spades);
    final allowed = {PlayerAction.hit, PlayerAction.stand};
    expect(const PersonalityAiDecisionPolicy(AiPersonality.conservative)
      .choose(hand, dealer, allowed), PlayerAction.stand);
    expect(const PersonalityAiDecisionPolicy(AiPersonality.balanced)
      .choose(hand, dealer, allowed), PlayerAction.hit);
  });

  test('personality never returns an illegal action', () {
    final hand = PlayerHand('test', cards: [
      const PlayingCard(1, Rank.five, Suit.clubs),
      const PlayingCard(2, Rank.six, Suit.hearts),
    ]);
    const dealer = PlayingCard(3, Rank.ten, Suit.spades);
    for (final personality in AiPersonality.values) {
      final action = PersonalityAiDecisionPolicy(personality)
        .choose(hand, dealer, {PlayerAction.stand});
      expect(action, PlayerAction.stand);
    }
  });
}
