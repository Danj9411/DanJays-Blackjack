import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

void main() {
  test('deadline cancels uncommitted bets without charging anyone', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: false, balanceUnits: 100);
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.nine),
      c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.eight),
    ]);
    final session = BlackjackSession(pool, shoe, clock: () => now);
    expect(() => session.openBetting(['a'], timeout: Duration.zero), throwsArgumentError);
    session.openBetting(['a', 'b'], timeout: const Duration(seconds: 30));
    expect(session.phase, SessionPhase.betting);
    expect(session.bettingDeadline, now.add(const Duration(seconds: 30)));
    session.submitBet('a', 5);
    session.markReady('a');
    expect(session.expireBetting(), isFalse);
    now = now.add(const Duration(seconds: 30));
    expect(session.expireBetting(), isTrue);
    expect(session.phase, SessionPhase.idle);
    expect(session.bettingDeadline, isNull);
    expect(session.submittedBets, isEmpty);
    expect(session.readyPlayers, isEmpty);
    expect(session.expireBetting(), isFalse);
    expect(pool.isBetting, isFalse);
    expect(pool.members.first.balanceUnits, 90);
    expect(shoe.remaining, 6);
  });

  test('late ready action cannot start an expired round', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven), c(4, Rank.eight),
    ]);
    final session = BlackjackSession(pool, shoe, clock: () => now);
    session.openBetting(['a'], timeout: const Duration(seconds: 1));
    session.submitBet('a', 5);
    now = now.add(const Duration(seconds: 2));
    expect(() => session.markReady('a'), throwsStateError);
    expect(session.phase, SessionPhase.idle);
    expect(session.currentRound, isNull);
    expect(pool.isBetting, isFalse);
    expect(shoe.remaining, 4);
  });

  test('successful readiness clears deadline and projects round phases', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven), c(4, Rank.eight),
    ]);
    final session = BlackjackSession(pool, shoe, clock: () => now);
    session.openBetting(['a'], timeout: const Duration(seconds: 10));
    session.submitBet('a', 5);
    final funded = session.markReady('a')!;
    expect(session.bettingDeadline, isNull);
    expect(session.phase, SessionPhase.playerTurns);
    now = now.add(const Duration(days: 1));
    expect(session.expireBetting(), isFalse);
    funded.act('a', PlayerAction.stand);
    expect(session.phase, SessionPhase.roundSettled);
    session.completeRound();
    expect(session.phase, SessionPhase.idle);
  });
}
