import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('expired insurance declines once and leaves main escrow untouched', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.six),
    ]));
    session.startRound([RoundSeat('p')], {'p': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionInsuranceTimer(session, clock: () => now);
    timer.synchronize();
    final deadline = timer.deadlines['p'];
    now = now.add(const Duration(seconds: 19));
    timer.synchronize();
    expect(timer.deadlines['p'], deadline);
    expect(timer.expire(), 0);
    now = now.add(const Duration(seconds: 1));
    expect(timer.expire(), 1);
    expect(session.currentRound!.insuranceChoices['p'], InsuranceChoice.none);
    expect(session.phase, SessionPhase.playerTurns);
    expect(timer.deadlines, isEmpty);
    expect(timer.expire(), 0);
    expect(session.currentRound!.wagers.escrow, {'p-h1': 5});
  });

  test('accepted choice removes its deadline without resetting other seats', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.ace),
      c(4, Rank.eight), c(5, Rank.seven), c(6, Rank.six),
    ]));
    session.startRound([RoundSeat('a'), RoundSeat('b')], {'a': 5, 'b': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionInsuranceTimer(session, clock: () => now);
    timer.synchronize();
    final bDeadline = timer.deadlines['b'];
    now = now.add(const Duration(seconds: 5));
    timer.choose('a', InsuranceChoice.none);
    expect(timer.deadlines.keys, {'b'});
    expect(timer.deadlines['b'], bDeadline);
    now = now.add(const Duration(seconds: 15));
    expect(timer.expire(), 1);
    expect(session.phase, SessionPhase.playerTurns);
    expect(session.currentRound!.insuranceChoices,
        {'a': InsuranceChoice.none, 'b': InsuranceChoice.none});
  });

  test('rejects invalid insurance timeout', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    expect(() => SessionInsuranceTimer(session, insuranceTimeout: Duration.zero),
        throwsArgumentError);
  });
}
