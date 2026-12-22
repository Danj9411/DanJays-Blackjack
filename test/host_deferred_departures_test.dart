import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

FundedRound pendingRound() {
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
  return session.markReady('p')!;
}

void main() {
  test('departure waits for full settlement and never runs during side phase', () {
    final funded = pendingRound();
    final departures = HostDeferredDepartures(funded);
    departures.schedule('p', DeferredDepartureReason.expiredDisconnect);
    expect(() => departures.applyAfterRound(), throwsStateError);
    funded.fundPendingSettlementWithPlan({'p': 35});
    expect(() => departures.applyAfterRound(), throwsStateError);
    // Continue via the round's normal insurance/turn path in the existing
    // funded-round integration suite; the queue itself must remain deferred.
    expect(funded.isSettled, isFalse);
    expect(departures.pending['p'], DeferredDepartureReason.expiredDisconnect);
  });

  test('queue rejects conflicting reasons and unknown seats', () {
    final departures = HostDeferredDepartures(pendingRound());
    departures.schedule('p', DeferredDepartureReason.forfeitAndLeave);
    expect(() => departures.schedule('p', DeferredDepartureReason.expiredDisconnect),
        throwsStateError);
    expect(() => departures.schedule('unknown', DeferredDepartureReason.expiredDisconnect),
        throwsArgumentError);
  });
}
