import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.spades);

FundedRound createWinningRound(PoolLedger pool, int stake) {
  // Player 19 beats dealer 17 after the dealer draws a two.
  final round = BlackjackRound(Shoe.ordered([
    c(1, Rank.ten), c(2, Rank.eight), c(3, Rank.nine),
    c(4, Rank.seven), c(5, Rank.two),
  ]), [RoundSeat('a')]);
  return FundedRound(pool, round, {'a': stake});
}

PoolLedger poolWithTwoMembers() {
  final pool = PoolLedger(minimumBetUnits: 20);
  pool.join('a', isHuman: true, balanceUnits: 200);
  pool.join('b', isHuman: false, balanceUnits: 200);
  return pool;
}

void main() {
  test('completed winning round pauses until equal contributions are paid', () {
    final pool = poolWithTwoMembers();
    final funded = createWinningRound(pool, 100);
    funded.start();
    funded.act('a', PlayerAction.stand);
    expect(funded.round.phase, RoundPhase.finished);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.isSettled, isFalse);
    expect(pool.isBetting, isTrue);
    expect(funded.settlementShortfallUnits, 20);
    expect(funded.settlementContributionPerMemberUnits, 10);
    expect(() => pool.leave('b'), throwsStateError);
    expect(() => pool.distribute(), throwsStateError);
    expect(() => pool.beginBetting(), throwsStateError);
    expect(funded.wagers.escrow, contains('a-h1'));
    expect(funded.fundPendingSettlement(), 10);
    expect(funded.isSettlementPending, isFalse);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(pool.potUnits, 0);
    expect(pool.members.firstWhere((m) => m.id == 'a').balanceUnits, 250);
    expect(pool.members.firstWhere((m) => m.id == 'b').balanceUnits, 150);
    expect(() => funded.fundPendingSettlement(), throwsStateError);
  });

  test('unaffordable settlement stays pending until player adds funds', () {
    final pool = poolWithTwoMembers();
    final funded = createWinningRound(pool, 160);
    funded.start();
    funded.act('a', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.settlementShortfallUnits, 80);
    expect(funded.settlementContributionPerMemberUnits, 40);
    final before = funded.wagers.totalUnits;
    expect(() => funded.fundPendingSettlement(), throwsStateError);
    expect(funded.wagers.totalUnits, before);
    expect(funded.isSettlementPending, isTrue);
    expect(pool.isBetting, isTrue);
    expect(() => pool.leave('a'), throwsStateError);
    funded.addFundsForSettlement('a', 40);
    expect(funded.fundPendingSettlement(), 40);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(pool.potUnits, 0);
    expect(pool.members.firstWhere((m) => m.id == 'a').balanceUnits, 320);
  });

  test('funding operations are unavailable without a pending settlement', () {
    final pool = poolWithTwoMembers();
    final funded = createWinningRound(pool, 100);
    expect(() => funded.fundPendingSettlement(), throwsStateError);
    expect(() => funded.addFundsForSettlement('a', 4), throwsStateError);
    funded.start();
    expect(() => funded.addFundsForSettlement('a', 4), throwsStateError);
  });
}
