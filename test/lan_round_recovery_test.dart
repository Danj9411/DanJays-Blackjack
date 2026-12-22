import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('LAN grace expiry schedules departure once and waits for settlement', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.hearts),
      const PlayingCard(2, Rank.seven, Suit.clubs),
      const PlayingCard(3, Rank.nine, Suit.spades),
      const PlayingCard(4, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(
        clock: () => now));
    final coordinator = HostSessionCoordinator(session);
    final bridge = LanRoundRecovery(session, coordinator, policy);
    expect(policy.accept('alice'), isTrue);
    policy.disconnected('alice');
    final originalEscrow = Map<String, int>.of(session.currentRound!.wagers.escrow);
    bridge.poll();
    expect(bridge.currentLoop!.departures.pending, isEmpty);
    now = now.add(const Duration(seconds: 40));
    bridge.poll();
    expect(bridge.currentLoop!.departures.pending['alice'],
        DeferredDepartureReason.expiredDisconnect);
    final revision = coordinator.revisions.value;
    bridge.poll();
    expect(coordinator.revisions.value, revision);
    expect(session.currentRound!.wagers.escrow, originalEscrow);
    expect(bridge.finishIfReady(), isNull);
    expect(pool.members.length, 1);
    session.act('alice', PlayerAction.stand);
    if (session.currentRound!.isSettlementPending) {
      bridge.poll();
      expect(bridge.currentLoop!.settleIfApproved(), isTrue);
    }
    expect(session.phase, SessionPhase.roundSettled);
    expect(bridge.finishIfReady(), isNotNull);
    expect(pool.inactiveHumanBalances.containsKey('alice'), isTrue);
    expect(bridge.finishIfReady(), isNull);
  });

  test('reconnect within grace cancels departure before expiry', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice']);
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final bridge = LanRoundRecovery(session, HostSessionCoordinator(session), policy);
    expect(policy.accept('alice'), isTrue);
    policy.disconnected('alice');
    now = now.add(const Duration(seconds: 20));
    expect(policy.accept('alice'), isTrue);
    now = now.add(const Duration(seconds: 30));
    bridge.poll();
    expect(policy.grace.expiredPlayers(), isEmpty);
    expect(session.isBettingOpen, isTrue);
  });
}
