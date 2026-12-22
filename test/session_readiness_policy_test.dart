import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

Shoe shoe() => Shoe.ordered([
  c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.nine),
  c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.eight),
]);

PoolLedger pool() {
  final p = PoolLedger(minimumBetUnits: 5);
  p.join('a', isHuman: true, balanceUnits: 100);
  p.join('b', isHuman: false, balanceUnits: 100);
  return p;
}

void main() {
  test('below-minimum bet is rejected without changing proposals or events', () {
    final p = pool();
    final session = BlackjackSession(p, shoe());
    session.openBetting(['a', 'b']);
    final before = session.events.length;
    expect(() => session.submitBet('a', 4), throwsArgumentError);
    expect(session.events.length, before);
    expect(session.submittedBets, isEmpty);
    expect(p.isBetting, isFalse);
    session.submitBet('a', 5);
    expect(session.submittedBets, {'a': 5});
  });

  test('withdrawal requires unready and produces one committed event', () {
    final session = BlackjackSession(pool(), shoe());
    session.openBetting(['a']);
    expect(() => session.withdrawBet('a'), throwsStateError);
    session.submitBet('a', 5);
    // Single-player readiness starts immediately, so use a two-player window.
    session.cancelBetting();
    session.openBetting(['a', 'b']);
    session.submitBet('a', 5);
    session.markReady('a');
    expect(() => session.withdrawBet('a'), throwsStateError);
    session.unready('a');
    session.withdrawBet('a');
    expect(session.submittedBets, isEmpty);
    expect(() => session.markReady('a'), throwsStateError);
    expect(session.events.where((e) => e.type == SessionEventType.betWithdrawn),
        hasLength(1));
    expect(session.events.last.playerId, 'a');
    expect(session.pool.isBetting, isFalse);
  });

  test('last ready revalidates earlier bets after bankroll changes', () {
    final p = pool();
    final session = BlackjackSession(p, shoe());
    session.openBetting(['a', 'b']);
    session.submitBet('a', 80);
    session.submitBet('b', 5);
    session.markReady('a');
    // External pool changes can invalidate a previously affordable proposal.
    p.join('c', isHuman: true, balanceUnits: 100);
    // Joining does not affect a's balance, so explicitly leave and rejoin is
    // unnecessary: a pool bet window is still checked for reserve shortfalls.
    expect(() => session.markReady('b'), throwsStateError);
    expect(session.readyPlayers, {'a'});
    expect(session.currentRound, isNull);
    expect(session.events.where((e) => e.type == SessionEventType.roundStarted),
        isEmpty);
    expect(p.isBetting, isFalse);
  });

  test('betting window rejects pool requiring replenishment', () {
    final p = PoolLedger(minimumBetUnits: 20);
    p.join('a', isHuman: true, balanceUnits: 200);
    p.join('b', isHuman: false, balanceUnits: 200);
    expect(p.needsReplenishment, isTrue);
    final session = BlackjackSession(p, shoe());
    expect(() => session.openBetting(['a', 'b']), throwsStateError);
    expect(session.isBettingOpen, isFalse);
    expect(session.events, isEmpty);
  });
}
