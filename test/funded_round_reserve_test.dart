import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);
BlackjackRound winningRound() => BlackjackRound(Shoe.ordered([
  card(1, Rank.ten), card(2, Rank.seven),
  card(3, Rank.nine), card(4, Rank.ten),
]), [RoundSeat('p')]);

void main() {
  test('solvent payout may finish below reserve; replenish before next round', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    final funded = FundedRound(pool, winningRound(), {'p': 5});
    funded.start();
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettlementPending, isFalse);
    expect(funded.isSettled, isTrue);
    expect(pool.potUnits, 15);
    expect(pool.needsReplenishment, isTrue);
    expect(() => pool.beginBetting(), throwsStateError);
    expect(pool.replenish(), 3);
    expect(pool.potUnits, 21);
    expect(pool.potUnits, greaterThanOrEqualTo(pool.reserveUnits));
    expect(pool.needsReplenishment, isFalse);
  });

  test('unaffordable zero-floor settlement leaves escrow intact', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 25);
    final funded = FundedRound(pool, winningRound(), {'p': 15});
    funded.start();
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.settlementShortfallUnits, 5);
    final before = funded.wagers.totalUnits;
    final escrowBefore = funded.wagers.escrow;
    expect(() => funded.fundPendingSettlement(), throwsStateError);
    expect(funded.wagers.totalUnits, before);
    expect(funded.wagers.escrow, escrowBefore);
    expect(funded.isSettlementPending, isTrue);
    funded.addFundsForSettlement('p', 5);
    expect(funded.fundPendingSettlement(), 5);
    expect(funded.isSettled, isTrue);
    expect(pool.potUnits, 0);
    expect(pool.needsReplenishment, isTrue);
  });
}
