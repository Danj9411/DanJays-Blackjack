import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('two simultaneous side winners contribute equally before either is paid', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 200);
    pool.join('b', isHuman: true, balanceUnits: 200);
    final shoe = Shoe.ordered([
      c(1, Rank.ten, Suit.hearts), c(2, Rank.eight, Suit.hearts),
      c(3, Rank.seven, Suit.hearts),
      c(4, Rank.nine, Suit.hearts), c(5, Rank.six, Suit.hearts),
      c(6, Rank.ten, Suit.clubs),
    ]);
    final session = BlackjackSession(pool, shoe);
    final initialTotal = pool.members.fold<int>(pool.potUnits,
        (sum, member) => sum + member.balanceUnits);
    session.openBetting(['a', 'b']);
    for (final id in ['a', 'b']) {
      session.submitBet(id, 5);
      session.submitSideBet(id, 5);
    }
    expect(session.markReady('a'), isNull);
    final funded = session.markReady('b')!;
    expect(funded.sideBetWins, {'a': true, 'b': true});
    expect(funded.isSideBetSettlementPending, isTrue);
    expect(funded.settlementShortfallUnits, 340);
    expect(funded.settlementContributionPerMemberUnits, 170);
    expect(funded.wagers.escrow.length, 4);
    expect(funded.wagers.totalUnits, initialTotal);
    expect(() => session.act('a', PlayerAction.stand), throwsStateError);
    expect(funded.wagers.totalUnits, initialTotal);
    expect(session.fundPendingSettlement(), 170);
    expect(funded.wagers.escrow, {'a-h1': 5, 'b-h1': 5});
    expect(funded.wagers.potUnits, 0);
    expect(funded.wagers.totalUnits, initialTotal);
    session.act('a', PlayerAction.stand);
    session.act('b', PlayerAction.stand);
    if (funded.isSettlementPending) session.fundPendingSettlement();
    expect(funded.isSettled, isTrue);
    expect(pool.potUnits, greaterThanOrEqualTo(0));
    expect(pool.members.fold<int>(pool.potUnits,
        (sum, member) => sum + member.balanceUnits), initialTotal);
    session.completeRound();
    expect(session.completedRounds, 1);
  });

  test('side payout and funding precede insurance offer and player turns', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 200);
    final shoe = Shoe.ordered([
      c(1, Rank.ten, Suit.hearts), c(2, Rank.ace, Suit.hearts),
      c(3, Rank.nine, Suit.hearts), c(4, Rank.seven, Suit.clubs),
    ]);
    final session = BlackjackSession(pool, shoe);
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.submitSideBet('p', 5);
    final funded = session.markReady('p')!;
    expect(funded.isSideBetSettlementPending, isTrue);
    expect(session.phase, SessionPhase.settlementPending);
    expect(session.events.where((e) =>
        e.type == SessionEventType.insuranceRequired), isEmpty);
    expect(() => session.chooseInsurance('p', InsuranceChoice.none),
        throwsStateError);
    expect(session.fundPendingSettlement(), 170);
    expect(funded.wagers.potUnits, 0);
    expect(session.phase, SessionPhase.insuranceDecision);
    final types = session.events.map((e) => e.type).toList();
    final sideCompleted = types.indexOf(SessionEventType.sideBetSettlementCompleted);
    final insuranceRequired = types.indexOf(SessionEventType.insuranceRequired);
    expect(sideCompleted, greaterThanOrEqualTo(0));
    expect(insuranceRequired, greaterThan(sideCompleted));
    session.chooseInsurance('p', InsuranceChoice.none);
    expect(session.phase, SessionPhase.playerTurns);
    session.act('p', PlayerAction.stand);
    if (funded.isSettlementPending) session.fundPendingSettlement();
    expect(funded.isSettled, isTrue);
    expect(pool.potUnits, greaterThanOrEqualTo(0));
  });
}
