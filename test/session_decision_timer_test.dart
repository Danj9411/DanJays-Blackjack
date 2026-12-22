import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('deadline expires at boundary and stands without extra wager', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.nine), c(4, Rank.ten),
    ]));
    session.startRound([RoundSeat('p')], {'p': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionDecisionTimer(session, clock: () => now);
    timer.synchronize();
    final originalDeadline = timer.deadline;
    expect(timer.activePlayerId, 'p');
    now = now.add(const Duration(seconds: 19));
    timer.synchronize();
    expect(timer.deadline, originalDeadline);
    expect(timer.expire(), isFalse);
    now = now.add(const Duration(seconds: 1));
    expect(timer.expire(), isTrue);
    expect(session.phase, SessionPhase.roundSettled);
    expect(timer.deadline, isNull);
    expect(session.currentRound!.wagers.escrow, isEmpty);
    expect(pool.members.first.balanceUnits, 95);
    // One player contributed 10 units at joining; winning 5 units
    // of profit reduces the pot from 10 to 5, not from 20 to 15.
    expect(pool.potUnits, 5);
    expect(timer.expire(), isFalse);
  });

  test('next seat receives a fresh deadline and prior deadline is not reused', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven),
      c(4, Rank.eight), c(5, Rank.eight), c(6, Rank.ten),
    ]));
    session.startRound([RoundSeat('a'), RoundSeat('b')], {'a': 5, 'b': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionDecisionTimer(session,
        decisionTimeout: const Duration(seconds: 10), clock: () => now);
    timer.synchronize();
    expect(timer.activePlayerId, 'a');
    now = now.add(const Duration(seconds: 10));
    expect(timer.expire(), isTrue);
    expect(timer.activePlayerId, 'b');
    expect(timer.deadline, now.add(const Duration(seconds: 10)));
    expect(timer.expire(), isFalse);
    now = now.add(const Duration(seconds: 10));
    expect(timer.expire(), isTrue);
    expect(session.phase, SessionPhase.roundSettled);
  });

  test('invalid timeout is rejected', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    expect(() => SessionDecisionTimer(session, decisionTimeout: Duration.zero),
        throwsArgumentError);
  });
}
