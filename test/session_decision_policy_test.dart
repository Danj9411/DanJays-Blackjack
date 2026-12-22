import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('accepted hit resets deadline for same hand; rejected action does not', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.five), c(2, Rank.seven),
      c(3, Rank.six), c(4, Rank.ten),
      c(5, Rank.two),
    ]));
    session.startRound([RoundSeat('p')], {'p': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionDecisionTimer(session, clock: () => now);
    timer.synchronize();
    final initial = timer.deadline;
    now = now.add(const Duration(seconds: 8));
    expect(() => timer.act('wrong', PlayerAction.hit), throwsStateError);
    expect(timer.deadline, initial);
    timer.act('p', PlayerAction.hit);
    expect(session.phase, SessionPhase.playerTurns);
    expect(timer.activeHandId, 'p-h1');
    expect(timer.deadline, now.add(const Duration(seconds: 20)));
    now = now.add(const Duration(seconds: 12));
    expect(timer.expire(), isFalse);
    now = now.add(const Duration(seconds: 8));
    expect(timer.expire(), isTrue);
    expect(session.phase, SessionPhase.roundSettled);
  });

  test('surrender policy uses surrender when legal, without drawing', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.six), c(4, Rank.ten),
    ]));
    session.startRound([RoundSeat('p')], {'p': 5});
    var now = DateTime.utc(2026, 1, 1);
    final timer = SessionDecisionTimer(session,
        timeoutPolicy: DecisionTimeoutPolicy.surrenderIfLegal,
        clock: () => now);
    timer.synchronize();
    expect(session.currentRound!.round.allowedActions,
        contains(PlayerAction.surrender));
    now = now.add(const Duration(seconds: 20));
    expect(timer.expire(), isTrue);
    expect(session.currentRound!.round.seats.single.hands.single.surrendered, isTrue);
    expect(session.phase, SessionPhase.roundSettled);
    expect(pool.members.single.balanceUnits, 87);
    expect(pool.potUnits, 13);
  });
}
