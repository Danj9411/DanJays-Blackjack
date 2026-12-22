import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

FundedRound pendingRound() {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('p', isHuman: true, balanceUnits: 28);
  final session = BlackjackSession(pool, Shoe.ordered([
    card(1, Rank.ten, Suit.hearts),
    card(2, Rank.seven, Suit.hearts),
    card(3, Rank.nine, Suit.hearts),
    card(4, Rank.ten, Suit.clubs),
  ]));
  session.openBetting(['p']);
  session.submitBet('p', 5);
  session.submitSideBet('p', 5);
  return session.markReady('p')!;
}

void main() {
  test('expired grace caps available funds and schedules one departure', () {
    final funded = pendingRound();
    final recovery = HostSettlementRecovery(funded);
    final departures = HostDeferredDepartures(funded);
    final revisions = HostRevision();
    var now = DateTime.utc(2026, 1, 1);
    final grace = ReconnectionGraceTracker(
        gracePeriod: const Duration(seconds: 40), clock: () => now);
    final expiry = HostDisconnectExpiry(grace, departures, revisions,
        recovery: recovery);
    grace.disconnect('p');
    expect(expiry.poll(), isEmpty);
    now = now.add(const Duration(seconds: 40));
    expect(expiry.poll(), ['p']);
    expect(recovery.plan.contributions['p'], 8);
    expect(recovery.plan.uncoveredUnits, 27);
    expect(departures.pending['p'], DeferredDepartureReason.expiredDisconnect);
    final revision = revisions.value;
    expect(expiry.poll(), isEmpty);
    expect(revisions.value, revision);
    expect(funded.isSettlementPending, isTrue);
  });

  test('reconnect before expiry does not schedule departure', () {
    final funded = pendingRound();
    final departures = HostDeferredDepartures(funded);
    final revisions = HostRevision();
    var now = DateTime.utc(2026, 1, 1);
    final grace = ReconnectionGraceTracker(
        gracePeriod: const Duration(seconds: 40), clock: () => now);
    final expiry = HostDisconnectExpiry(grace, departures, revisions);
    grace.disconnect('p');
    now = now.add(const Duration(seconds: 20));
    expect(grace.reconnect('p'), isTrue);
    now = now.add(const Duration(seconds: 50));
    expect(expiry.poll(), isEmpty);
    expect(departures.pending, isEmpty);
  });
}
