import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

void main() {
  const policy = AiDecisionPolicy();
  const all = {PlayerAction.hit, PlayerAction.stand,
    PlayerAction.doubleDown, PlayerAction.split, PlayerAction.surrender};

  test('AI chooses split for eights and aces when legal', () {
    final eights = PlayerHand('h', cards: [c(1, Rank.eight), c(2, Rank.eight)]);
    final aces = PlayerHand('a', cards: [c(3, Rank.ace), c(4, Rank.ace)]);
    expect(policy.choose(eights, c(5, Rank.ten), all), PlayerAction.split);
    expect(policy.choose(aces, c(6, Rank.six), all), PlayerAction.split);
  });

  test('AI never chooses a disallowed action', () {
    final hand = PlayerHand('h', cards: [c(1, Rank.five), c(2, Rank.six)]);
    expect(policy.choose(hand, c(3, Rank.six), {PlayerAction.hit, PlayerAction.stand}),
        PlayerAction.hit);
    expect(policy.choose(hand, c(3, Rank.six), {PlayerAction.stand}),
        PlayerAction.stand);
    expect(() => policy.choose(hand, c(3, Rank.six), {}), throwsStateError);
  });

  test('AI places its own main and optional side wager', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    final bot = AiPlayerController(session, 'bot', playSideBet: true);
    session.openBetting(['human', 'bot']);
    bot.betAndReady();
    expect(session.submittedBets['bot'], 5);
    expect(session.submittedSideBets['bot'], 5);
    expect(session.readyPlayers, contains('bot'));
    expect(session.submittedBets.containsKey('human'), isFalse);
    expect(() => AiPlayerController(session, 'human'), throwsArgumentError);
  });
}
