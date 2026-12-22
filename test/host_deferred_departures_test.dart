import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('departure waits for full settlement and never runs during side phase', () {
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
    expect(() => departures.applyAfterRound(), throwsStateError);
    funded.fundPendingSettlementWithPlan({'p': 35});
    session.observeRoundStatus();
    expect(() => departures.applyAfterRound(), throwsStateError);
    session.act('p', PlayerAction.stand);
    funded.fundPendingSettlementWithPlan({'p': 5});
    session.observeRoundStatus();
    expect(funded.isSettled, isTrue);
    final potBefore = pool.potUnits;
    final bankrollBefore = pool.members.single.balanceUnits;
    final shares = departures.applyAfterRound();
    expect(shares['p'], potBefore);
    expect(pool.inactiveHumanBalances['p'], bankrollBefore + potBefore);
    expect(pool.members, isEmpty);
    expect(() => departures.applyAfterRound(), throwsStateError);
  });

  test('queue rejects conflicting reasons and unknown seats', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final funded = FundedRound(pool, BlackjackRound([], Shoe.ordered([])), {});
    final departures = HostDeferredDepartures(funded);
    departures.schedule('p', DeferredDepartureReason.forfeitAndLeave);
    expect(() => departures.schedule('p', DeferredDepartureReason.expiredDisconnect),
        throwsStateError);
    expect(() => departures.schedule('unknown', DeferredDepartureReason.expiredDisconnect),
        throwsArgumentError);
  });
}
