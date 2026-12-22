import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('player-bound commands only change that player betting state', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    final alice = PlayerSession(session, 'alice');
    final bob = PlayerSession(session, 'bob');
    session.openBetting(['alice', 'bob']);
    alice.submitBet(5);
    alice.submitSideBet(5);
    expect(session.submittedBets, {'alice': 5});
    expect(session.submittedSideBets, {'alice': 5});
    expect(bob.view.viewerMainBetUnits, isNull);
    expect(bob.view.viewerSideBetUnits, isNull);
    alice.withdrawSideBet();
    expect(session.submittedSideBets, isEmpty);
  });

  test('reconnect returns current view and only unseen events', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    final first = PlayerSession(session, 'alice');
    session.openBetting(['alice']);
    final cursor = session.events.last.sequence;
    first.submitBet(5);
    final reconnected = PlayerSession(session, 'alice');
    final snapshot = reconnected.reconnect(afterSequence: cursor);
    expect(snapshot.view.viewerMainBetUnits, 5);
    expect(snapshot.missedEvents.length, 1);
    expect(snapshot.missedEvents.single.sequence, greaterThan(cursor));
    expect(() => snapshot.missedEvents.clear(), throwsUnsupportedError);
    expect(reconnected.reconnect(afterSequence: session.events.last.sequence)
        .missedEvents, isEmpty);
  });

  test('unknown player cannot create a bound session', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    expect(() => PlayerSession(session, 'intruder'), throwsArgumentError);
  });
}
