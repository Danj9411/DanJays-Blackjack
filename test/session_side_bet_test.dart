import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/session_events.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('side bet is submitted, funded, paused and settled through session', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 200);
    final shoe = Shoe.ordered([
      c(1, Rank.ten, Suit.hearts), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.nine, Suit.hearts), c(4, Rank.ten, Suit.clubs),
    ]);
    final session = BlackjackSession(pool, shoe);
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.submitSideBet('p', 5);
    final funded = session.markReady('p')!;
    expect(session.phase, SessionPhase.settlementPending);
    expect(funded.isSideBetSettlementPending, isTrue);
    expect(session.events.any((e) =>
        e.type == SessionEventType.sideBetSettlementPending), isTrue);
    expect(() => session.act('p', PlayerAction.stand), throwsStateError);
    expect(session.fundPendingSettlement(), 45);
    expect(session.phase, SessionPhase.playerTurns);
    expect(session.events.any((e) =>
        e.type == SessionEventType.sideBetSettlementCompleted), isTrue);
    session.act('p', PlayerAction.stand);
    expect(session.phase, SessionPhase.settlementPending);
    expect(session.fundPendingSettlement(), 5);
    expect(session.phase, SessionPhase.roundSettled);
    session.completeRound();
    expect(session.completedRounds, 1);
  });

  test('side wagers are optional, withdrawable and checked with main bankroll', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 20);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    expect(() => session.submitSideBet('p', 6), throwsStateError);
    session.submitSideBet('p', 5);
    expect(session.submittedSideBets['p'], 5);
    session.withdrawSideBet('p');
    expect(session.submittedSideBets, isEmpty);
    session.submitSideBet('p', 5);
    session.withdrawBet('p');
    expect(session.submittedSideBets, isEmpty);
    expect(session.submittedBets, isEmpty);
  });
}
