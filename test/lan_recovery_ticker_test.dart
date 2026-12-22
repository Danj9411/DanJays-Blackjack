import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('host tick expires disconnected seat once without changing escrow', () {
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
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final coordinator = HostSessionCoordinator(session);
    final recovery = LanRoundRecovery(session, coordinator, policy);
    final ticker = LanRecoveryTicker(recovery);
    expect(policy.accept('alice'), isTrue);
    policy.disconnected('alice');
    final escrow = Map<String, int>.of(session.currentRound!.wagers.escrow);
    ticker.tick();
    expect(recovery.currentLoop!.departures.pending, isEmpty);
    now = now.add(const Duration(seconds: 40));
    ticker.tick();
    expect(recovery.currentLoop!.departures.pending['alice'],
        DeferredDepartureReason.expiredDisconnect);
    final revision = coordinator.revisions.value;
    ticker.tick();
    expect(coordinator.revisions.value, revision);
    expect(session.currentRound!.wagers.escrow, escrow);
    expect(pool.members.length, 1);
  });

  test('ticker start and stop are idempotent', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice']);
    final recovery = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    final ticker = LanRecoveryTicker(recovery);
    addTearDown(ticker.stop);
    expect(ticker.isRunning, isFalse);
    ticker.start();
    ticker.start();
    expect(ticker.isRunning, isTrue);
    ticker.stop();
    ticker.stop();
    expect(ticker.isRunning, isFalse);
  });

  test('nonpositive polling interval is rejected', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final recovery = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    expect(() => LanRecoveryTicker(recovery, interval: Duration.zero),
        throwsArgumentError);
  });
}
