import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('host betting transition invalidates stale player command', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final revisions = HostRevision();
    final host = HostSessionCoordinator(session, revisions: revisions);
    final commands = HostSessionCommands(session, revisions: revisions);
    host.openBetting(['alice']);
    expect(commands.revision, 1);
    final seat = HostSeatBinding('alice');
    expect(() => commands.submit(seat, const SessionCommandRequest(
        commandId: 'old', expectedRevision: 0,
        kind: SessionCommandKind.submitBet, units: 5)), throwsStateError);
    final receipt = commands.submit(seat, const SessionCommandRequest(
        commandId: 'new', expectedRevision: 1,
        kind: SessionCommandKind.submitBet, units: 5));
    expect(receipt.revision, 2);
    expect(revisions.value, 2);
  });

  test('expired betting invalidates commands and repeated polls do not advance', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4), clock: () => now);
    final revisions = HostRevision();
    final host = HostSessionCoordinator(session, revisions: revisions);
    host.openBetting(['alice']);
    expect(revisions.value, 1);
    now = now.add(const Duration(seconds: 20));
    expect(host.poll().bettingExpired, isTrue);
    expect(revisions.value, 2);
    expect(host.poll().changed, isFalse);
    expect(revisions.value, 2);
  });

  test('failed host transition does not advance revision', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final revisions = HostRevision();
    final host = HostSessionCoordinator(session, revisions: revisions);
    expect(() => host.completeRound(), throwsStateError);
    expect(() => host.fundPendingSettlement(), throwsStateError);
    expect(revisions.value, 0);
  });
}
