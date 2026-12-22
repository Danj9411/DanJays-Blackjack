import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('settled round advances once and opens the next betting window', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.six, Suit.spades), c(4, Rank.ten, Suit.diamonds),
      c(5, Rank.ten, Suit.hearts), c(6, Rank.seven, Suit.clubs),
      c(7, Rank.nine, Suit.diamonds), c(8, Rank.ten, Suit.spades),
    ]));
    final coordinator = HostSessionCoordinator(session);
    final advance = HostAutoRoundAdvance(session, coordinator);
    expect(advance.advanceIfReady(), isFalse);
    session.startRound([RoundSeat('alice')], {'alice': 5});
    expect(advance.advanceIfReady(), isFalse);
    session.act('alice', PlayerAction.stand);
    expect(session.phase, SessionPhase.roundSettled);
    expect(pool.needsReplenishment, isFalse);
    final before = coordinator.revisions.value;
    expect(advance.advanceIfReady(), isTrue);
    expect(session.completedRounds, 1);
    expect(session.isBettingOpen, isTrue);
    expect(session.bettingPlayers, ['alice']);
    expect(coordinator.revisions.value, before + 2);
    expect(advance.advanceIfReady(), isFalse);
    expect(session.completedRounds, 1);
    session.submitBet('alice', 5);
    expect(session.markReady('alice'), isNotNull);
    expect(session.completedRounds, 1);
  });

  test('winner payout below reserve closes round but pauses next betting', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.nine, Suit.spades), c(4, Rank.ten, Suit.diamonds),
    ]));
    final coordinator = HostSessionCoordinator(session);
    final advance = HostAutoRoundAdvance(session, coordinator);
    session.startRound([RoundSeat('alice')], {'alice': 5});
    session.act('alice', PlayerAction.stand);
    expect(session.phase, SessionPhase.roundSettled);
    expect(pool.needsReplenishment, isTrue);
    final potBefore = pool.potUnits;
    expect(advance.advanceIfReady(), isTrue);
    expect(session.completedRounds, 1);
    expect(session.isBettingOpen, isFalse);
    expect(pool.potUnits, potBefore);
    expect(advance.advanceIfReady(), isFalse);
  });

  test('pending settlement is never closed or charged by round advancement', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final coordinator = HostSessionCoordinator(session);
    final advance = HostAutoRoundAdvance(session, coordinator);
    session.openBetting(['alice']);
    session.submitBet('alice', 5);
    expect(advance.advanceIfReady(), isFalse);
    expect(session.isBettingOpen, isTrue);
    expect(session.submittedBets['alice'], 5);
    expect(session.completedRounds, 0);
  });
}
