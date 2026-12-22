import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/host_command_gateway.dart';
import 'package:danjays_blackjack_core/src/host_session_commands.dart';
import 'package:test/test.dart';

void main() {
  late BlackjackSession session;
  late HostSessionCommands host;
  late HostSeatBinding alice;
  late HostSeatBinding bob;

  setUp(() {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice', 'bob']);
    host = HostSessionCommands(session);
    alice = HostSeatBinding('alice');
    bob = HostSeatBinding('bob');
  });

  test('host-bound bet and side bet return viewer-specific projection', () {
    final first = host.submit(alice, const SessionCommandRequest(
        commandId: 'a1', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5));
    expect(first.view.viewerMainBetUnits, 5);
    expect(first.revision, 1);
    final second = host.submit(alice, const SessionCommandRequest(
        commandId: 'a2', expectedRevision: 1,
        kind: SessionCommandKind.submitSideBet, units: 5));
    expect(second.view.viewerSideBetUnits, 5);
    final other = PlayerSession(session, 'bob').view;
    expect(other.viewerMainBetUnits, isNull);
    expect(other.viewerSideBetUnits, isNull);
  });

  test('replayed bet is not submitted again and revision is stable', () {
    const request = SessionCommandRequest(
        commandId: 'bet', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5);
    host.submit(alice, request);
    final eventCount = session.events.length;
    final again = host.submit(alice, request);
    expect(again.revision, 1);
    expect(host.revision, 1);
    expect(session.events.length, eventCount);
  });

  test('reusing ID with altered stake and stale commands are rejected', () {
    host.submit(alice, const SessionCommandRequest(
        commandId: 'bet', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5));
    expect(() => host.submit(alice, const SessionCommandRequest(
        commandId: 'bet', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 10)), throwsStateError);
    expect(() => host.submit(bob, const SessionCommandRequest(
        commandId: 'other', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5)), throwsStateError);
    expect(session.submittedBets, {'alice': 5});
  });

  test('failed command leaves revision unchanged and can be retried', () {
    const request = SessionCommandRequest(
        commandId: 'ready', expectedRevision: 0,
        kind: SessionCommandKind.ready);
    expect(() => host.submit(alice, request), throwsStateError);
    expect(host.revision, 0);
    host.submit(alice, const SessionCommandRequest(
        commandId: 'bet', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5));
    expect(host.submit(alice, const SessionCommandRequest(
        commandId: 'ready', expectedRevision: 1,
        kind: SessionCommandKind.ready)).revision, 2);
    expect(session.readyPlayers, contains('alice'));
  });

  test('other seat cannot unready Alice', () {
    host.submit(alice, const SessionCommandRequest(
        commandId: 'a-bet', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5));
    host.submit(alice, const SessionCommandRequest(
        commandId: 'a-ready', expectedRevision: 1,
        kind: SessionCommandKind.ready));
    expect(() => host.submit(bob, const SessionCommandRequest(
        commandId: 'b-unready', expectedRevision: 2,
        kind: SessionCommandKind.unready)), throwsStateError);
    expect(session.readyPlayers, contains('alice'));
    expect(host.revision, 2);
  });
}
