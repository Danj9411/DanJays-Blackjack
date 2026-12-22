import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

BlackjackRound winningRound() => BlackjackRound(Shoe.ordered([
  card(1, Rank.ten), card(2, Rank.seven),
  card(3, Rank.nine), card(4, Rank.ten),
]), [RoundSeat('p')]);

void main() {
  test('reserve-enabled main settlement pauses, collects equally, then pays', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final funded = FundedRound(pool, winningRound(), {'p': 5},
        enforceSettlementReserve: true);
    funded.start();
    funded.act('p', PlayerAction.stand);

    expect(funded.isSettlementPending, isTrue);
    expect(funded.isSettled, isFalse);
    expect(pool.isBetting, isTrue);
    expect(funded.settlementShortfallUnits, 5);
    expect(funded.settlementContributionPerMemberUnits, 5);
    expect(funded.wagers.escrow, isNotEmpty);

    expect(funded.fundPendingSettlement(), 5);
    expect(funded.isSettled, isTrue);
    expect(funded.isSettlementPending, isFalse);
    expect(pool.isBetting, isFalse);
    expect(pool.potUnits, pool.reserveUnits);
    expect(pool.members.single.balanceUnits, 90);
  });

  test('unaffordable reserve contribution preserves escrow until funds added', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 15);
    final funded = FundedRound(pool, winningRound(), {'p': 5},
        enforceSettlementReserve: true);
    funded.start();
    funded.act('p', PlayerAction.stand);

    final before = funded.wagers.totalUnits;
    final escrowBefore = funded.wagers.escrow;
    expect(() => funded.fundPendingSettlement(), throwsStateError);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.wagers.totalUnits, before);
    expect(funded.wagers.escrow, escrowBefore);

    funded.addFundsForSettlement('p', 5);
    expect(funded.fundPendingSettlement(), 5);
    expect(pool.potUnits, pool.reserveUnits);
    expect(funded.isSettled, isTrue);
  });
}
