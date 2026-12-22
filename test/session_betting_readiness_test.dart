import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

PoolLedger pool() {
  final result = PoolLedger(minimumBetUnits: 5);
  result.join('a', isHuman: true, balanceUnits: 100);
  result.join('b', isHuman: false, balanceUnits: 100);
  return result;
}

Shoe shoe() => Shoe.ordered([
  c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.nine),
  c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.eight),
]);

void main() {
  test('all ready transitions once into a funded round', () {
    final sharedPool = pool();
    final session = BlackjackSession(sharedPool, shoe());
    session.openBetting(['a', 'b']);
    expect(session.isBettingOpen, isTrue);
    expect(() => session.markReady('a'), throwsStateError);
    session.submitBet('a', 5);
    session.submitBet('b', 5);
    expect(session.markReady('a'), isNull);
    expect(session.readyPlayers, {'a'});
    expect(sharedPool.isBetting, isFalse);
    expect(() => session.submitBet('a', 10), throwsStateError);
    expect(() => session.markReady('a'), throwsStateError);
    final started = session.markReady('b');
    expect(started, isNotNull);
    final funded = started!;
    expect(session.isBettingOpen, isFalse);
    expect(session.currentRound, same(funded));
    expect(funded.wagers.escrow, {'a-h1': 5, 'b-h1': 5});
    expect(funded.round.phase, RoundPhase.playerTurns);
    funded.act('a', PlayerAction.stand);
    funded.act('b', PlayerAction.stand);
    expect(funded.isSettled, isTrue);
    session.completeRound();
    expect(session.completedRounds, 1);
  });

  test('invalid and duplicate bets or participants cannot alter funds', () {
    final sharedPool = pool();
    final session = BlackjackSession(sharedPool, shoe());
    expect(() => session.openBetting(['a', 'a']), throwsArgumentError);
    expect(() => session.openBetting(['outsider']), throwsArgumentError);
    session.openBetting(['a', 'b']);
    expect(() => session.openBetting(['a']), throwsStateError);
    expect(() => session.startRound([RoundSeat('a')], {'a': 5}), throwsStateError);
    expect(() => session.submitBet('a', 0), throwsArgumentError);
    expect(() => session.submitBet('a', 1000), throwsStateError);
    expect(() => session.submitBet('outsider', 5), throwsStateError);
    session.submitBet('a', 10);
    session.submitBet('a', 5);
    session.markReady('a');
    session.unready('a');
    session.submitBet('a', 10);
    expect(session.submittedBets['a'], 10);
    expect(sharedPool.isBetting, isFalse);
    expect(sharedPool.members.first.balanceUnits, 90);
    session.cancelBetting();
    expect(session.isBettingOpen, isFalse);
    expect(session.submittedBets, isEmpty);
    expect(session.readyPlayers, isEmpty);
    expect(sharedPool.isBetting, isFalse);
  });

  test('failed final readiness leaves betting open and shoe unchanged', () {
    final sharedPool = pool();
    final shortShoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven),
      c(4, Rank.eight), c(5, Rank.two),
    ]);
    final session = BlackjackSession(sharedPool, shortShoe);
    session.openBetting(['a', 'b']);
    session.submitBet('a', 5);
    session.submitBet('b', 5);
    session.markReady('a');
    expect(() => session.markReady('b'), throwsStateError);
    expect(session.isBettingOpen, isTrue);
    expect(session.readyPlayers, {'a'});
    expect(session.submittedBets, {'a': 5, 'b': 5});
    expect(session.currentRound, isNull);
    expect(sharedPool.isBetting, isFalse);
    expect(shortShoe.remaining, 5);
    session.cancelBetting();
  });
}
