import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

FundedRound pendingRound({int bankroll = 200}) {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('p', isHuman: true, balanceUnits: bankroll);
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
  test('approval is required and cannot settle twice', () {
    final funded = pendingRound();
    final recovery = HostSettlementRecovery(funded);
    expect(recovery.plan.contributions, {'p': 35});
    expect(recovery.canCommit, isFalse);
    expect(() => recovery.commit(), throwsStateError);
    expect(funded.isSettlementPending, isTrue);
    expect(() => recovery.approveContribution('p', 34), throwsStateError);
    recovery.approveContribution('p', 35);
    expect(recovery.canCommit, isTrue);
    recovery.commit();
    expect(recovery.isCompleted, isTrue);
    expect(funded.areSideBetsSettled, isTrue);
    expect(() => recovery.commit(), throwsStateError);
  });

  test('deposit invalidates prior approval and is not a settlement debit', () {
    final funded = pendingRound();
    final recovery = HostSettlementRecovery(funded);
    recovery.approveContribution('p', 35);
    final before = funded.wagers.balances['p']!;
    recovery.addFunds('p', 20);
    expect(funded.wagers.balances['p'], before + 20);
    expect(recovery.canCommit, isFalse);
    recovery.approveContribution('p', 35);
    recovery.commit();
    expect(funded.wagers.balances['p'], before + 20 - 35 + 50);
  });

  test('expired disconnect auto-authorizes capped contribution', () {
    // 28 initial - 10 pool buy-in - 10 wager escrow = 8 available.
    final funded = pendingRound(bankroll: 28);
    final recovery = HostSettlementRecovery(funded);
    expect(funded.wagers.balances['p'], 8);
    expect(recovery.plan.requiresAddFundsOrForfeitAndLeave, {'p'});
    recovery.expireDisconnectedPlayer('p');
    expect(recovery.plan.contributions['p'], 8);
    expect(recovery.plan.uncoveredUnits, 27);
    expect(recovery.plan.isFundable, isFalse);
    expect(recovery.pendingDepartureIds, {'p'});
    expect(() => recovery.commit(), throwsStateError);
    expect(funded.isSettlementPending, isTrue);
  });

  test('Forfeit & Leave is distinct and cannot be approved twice', () {
    final funded = pendingRound(bankroll: 28);
    final recovery = HostSettlementRecovery(funded);
    recovery.forfeitAndLeave('p');
    expect(recovery.pendingDepartureIds, {'p'});
    expect(recovery.plan.contributions['p'], 8);
    expect(recovery.plan.uncoveredUnits, 27);
    expect(() => recovery.forfeitAndLeave('p'), throwsStateError);
    expect(() => recovery.addFunds('p', 5), throwsStateError);
    expect(() => recovery.approveContribution('p', 10), throwsStateError);
  });
}
