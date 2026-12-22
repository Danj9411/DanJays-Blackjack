import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('reconnect restores revision and redacts other players bets', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    final revision = HostRevision();
    final host = HostSessionCoordinator(session, revisions: revision);
    host.openBetting(['alice', 'bob']);
    final commands = HostSessionCommands(session, revisions: revision);
    final alice = HostSeatBinding('alice');
    final bob = HostSeatBinding('bob');
    final reconnect = HostReconnection(session, revision,
        grace: ReconnectionGraceTracker(clock: () => now));
    reconnect.disconnect(alice);
    commands.submit(bob, SessionCommandRequest(
        commandId: 'bob-bet', expectedRevision: revision.value,
        kind: SessionCommandKind.submitBet, units: 10));
    commands.submit(alice, SessionCommandRequest(
        commandId: 'alice-bet', expectedRevision: revision.value,
        kind: SessionCommandKind.submitBet, units: 5));
    final snapshot = reconnect.reconnect(alice);
    expect(snapshot.revision, revision.value);
    expect(snapshot.latestSequence, session.events.length);
    expect(snapshot.view.viewerMainBetUnits, 5);
    expect(snapshot.events.any((event) => event.playerId == 'bob'), isFalse);
    expect(snapshot.events.any((event) => event.playerId == 'alice'), isTrue);
    expect(snapshot.events.any((event) => event.amountUnits == 10), isFalse);
    expect(reconnect.grace.deadlines, isEmpty);
    expect(() => reconnect.reconnect(alice), throwsStateError);
  });

  test('expired grace does not restore ownership or mutate finances', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final reconnect = HostReconnection(session, HostRevision(),
        grace: ReconnectionGraceTracker(clock: () => now));
    final seat = HostSeatBinding('alice');
    reconnect.disconnect(seat);
    final balance = pool.members.single.balanceUnits;
    now = now.add(const Duration(seconds: 40));
    expect(() => reconnect.reconnect(seat), throwsStateError);
    expect(pool.members.single.balanceUnits, balance);
    expect(reconnect.grace.expiredPlayers(), contains('alice'));
  });

  test('unknown seat and invalid event cursor are rejected', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final reconnect = HostReconnection(session, HostRevision());
    expect(() => reconnect.disconnect(HostSeatBinding('intruder')),
        throwsArgumentError);
    final seat = HostSeatBinding('alice');
    reconnect.disconnect(seat);
    expect(() => reconnect.reconnect(seat, afterSequence: 999),
        throwsArgumentError);
    expect(reconnect.grace.isWithinGrace('alice'), isTrue);
  });
}
