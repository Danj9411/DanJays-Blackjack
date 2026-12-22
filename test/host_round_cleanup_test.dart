import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('settled round closes and expired player receives share exactly once', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      PlayingCard(1, Rank.ten, Suit.hearts),
      PlayingCard(2, Rank.seven, Suit.clubs),
      PlayingCard(3, Rank.nine, Suit.spades),
      PlayingCard(4, Rank.ten, Suit.diamonds),
    ]));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    final funded = session.markReady('p')!;
    final departures = HostDeferredDepartures(funded);
    departures.schedule('p', DeferredDepartureReason.expiredDisconnect);
    final revisions = HostRevision();
    final grace = ReconnectionGraceTracker();
    grace.disconnect('p');
    final cleanup = HostRoundCleanup(session, departures, grace, revisions);
    expect(() => cleanup.finish(), throwsStateError);
    session.act('p', PlayerAction.stand);
    if (funded.isSettlementPending) {
      funded.fundPendingSettlementWithPlan({'p': funded.settlementShortfallUnits});
      session.observeRoundStatus();
    }
    expect(funded.isSettled, isTrue);
    final potBefore = pool.potUnits;
    final bankrollBefore = pool.members.single.balanceUnits;
    final shares = cleanup.finish();
    expect(shares['p'], potBefore);
    expect(pool.inactiveHumanBalances['p'], bankrollBefore + potBefore);
    expect(pool.members, isEmpty);
    expect(session.completedRounds, 1);
    expect(grace.deadlines.containsKey('p'), isFalse);
    expect(() => cleanup.finish(), throwsStateError);
  });
}
