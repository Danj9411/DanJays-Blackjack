import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('cannot finish while a payout is still waiting for funding', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      card(1, Rank.ten, Suit.hearts),
      card(2, Rank.seven, Suit.hearts),
      card(3, Rank.nine, Suit.hearts),
      card(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.submitSideBet('p', 5);
    final funded = session.markReady('p')!;
    final departures = HostDeferredDepartures(funded);
    departures.schedule('p', DeferredDepartureReason.expiredDisconnect);
    final revisions = HostRevision();
    final cleanup = HostRoundCleanup(session, revisions, departures);
    expect(() => cleanup.finish(), throwsStateError);
    expect(pool.members.single.id, 'p');
    expect(session.phase, SessionPhase.settlementPending);
  });

  test('paid round removes expired player and preserves bankroll', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      card(1, Rank.ten, Suit.hearts),
      card(2, Rank.seven, Suit.hearts),
      card(3, Rank.nine, Suit.hearts),
      card(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.submitSideBet('p', 5);
    final funded = session.markReady('p')!;
    final departures = HostDeferredDepartures(funded);
    departures.schedule('p', DeferredDepartureReason.expiredDisconnect);
    funded.fundPendingSettlementWithPlan({'p': 35});
    session.observeRoundStatus();
    session.act('p', PlayerAction.stand);
    funded.fundPendingSettlementWithPlan({'p': 5});
    session.observeRoundStatus();
    final revisions = HostRevision();
    final cleanup = HostRoundCleanup(session, revisions, departures);
    final balance = pool.members.single.balanceUnits;
    final result = cleanup.finish();
    expect(result.hasActivePlayers, isFalse);
    expect(result.needsMoreFunds, isFalse);
    expect(pool.inactiveHumanBalances['p'], balance + result.returnedPotShares['p']!);
    expect(session.completedRounds, 1);
    expect(() => cleanup.finish(), throwsStateError);
  });
}
