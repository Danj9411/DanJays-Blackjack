import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('human and AI play through one shared funded round', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.ten),
      c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.seven),
    ]);
    final session = BlackjackSession(pool, shoe);
    final bot = AiPlayerController(session, 'bot',
        bettingProfile: const AiBettingProfile(mainBetMultiplier: 2));
    session.openBetting(['human', 'bot']);
    session.submitBet('human', 5);
    bot.betAndReady();
    expect(session.submittedBets['bot'], 10);
    session.markReady('human');
    expect(session.phase, SessionPhase.playerTurns);
    expect(bot.actIfTurn(), isFalse);
    session.act('human', PlayerAction.stand);
    expect(bot.actIfTurn(), isTrue);
    expect(session.phase, SessionPhase.roundSettled);
    session.completeRound();
    expect(session.completedRounds, 1);
    expect(pool.isBetting, isFalse);
  });
}
