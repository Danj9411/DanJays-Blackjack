import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('planned funding settles side bets then main hands without duplicate charges', () {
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
    expect(funded.isSideBetSettlementPending, isTrue);
    expect(funded.settlementShortfallUnits, 35);
    final balanceBefore = funded.wagers.balances['p'];
    final escrowBefore = Map<String, int>.of(funded.wagers.escrow);
    expect(() => funded.fundPendingSettlementWithPlan({'p': 34}),
        throwsStateError);
    expect(funded.wagers.balances['p'], balanceBefore);
    expect(funded.wagers.escrow, escrowBefore);
    expect(funded.isSideBetSettlementPending, isTrue);
    funded.fundPendingSettlementWithPlan({'p': 35});
    session.observeRoundStatus();
    expect(funded.areSideBetsSettled, isTrue);
    expect(funded.wagers.potUnits, 0);
    expect(session.phase, SessionPhase.playerTurns);
    session.act('p', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.settlementShortfallUnits, 5);
    expect(() => funded.fundPendingSettlementWithPlan({'p': 4}),
        throwsStateError);
    expect(funded.isSettled, isFalse);
    funded.fundPendingSettlementWithPlan({'p': 5});
    session.observeRoundStatus();
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(pool.potUnits, 0);
    expect(() => funded.fundPendingSettlementWithPlan({'p': 5}),
        throwsStateError);
    session.completeRound();
    expect(pool.needsReplenishment, isTrue);
  });
}
