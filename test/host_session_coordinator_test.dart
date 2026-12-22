import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

void main() {
  test('host polling expires betting once without charging proposals', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4), clock: () => now);
    final host = HostSessionCoordinator(session);
    host.openBetting(['alice'], timeout: const Duration(seconds: 20));
    session.submitBet('alice', 5);
    expect(host.poll().changed, isFalse);
    now = now.add(const Duration(seconds: 20));
    final result = host.poll();
    expect(result.bettingExpired, isTrue);
    expect(session.phase, SessionPhase.idle);
    expect(session.submittedBets, isEmpty);
    expect(pool.members.single.balanceUnits, 90);
    expect(host.poll().changed, isFalse);
  });

  test('host decision timeout stands once at deadline', () {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final shoe = Shoe.ordered([
      card(1, Rank.ten), card(2, Rank.nine),
      card(3, Rank.seven), card(4, Rank.eight),
    ]);
    final session = BlackjackSession(pool, shoe);
    final timer = SessionDecisionTimer(session, clock: () => now);
    final host = HostSessionCoordinator(session, decisions: timer);
    host.openBetting(['alice']);
    session.submitBet('alice', 5);
    session.markReady('alice');
    expect(session.phase, SessionPhase.playerTurns);
    expect(host.poll().decisionExpired, isFalse);
    now = now.add(const Duration(seconds: 20));
    expect(host.poll().decisionExpired, isTrue);
    expect(session.phase, SessionPhase.roundSettled);
    expect(host.poll().changed, isFalse);
    host.completeRound();
    expect(session.phase, SessionPhase.idle);
    expect(() => host.completeRound(), throwsStateError);
  });

  test('host rejects funding when no settlement is pending', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final host = HostSessionCoordinator(session);
    expect(() => host.fundPendingSettlement(), throwsStateError);
  });

  test('timers from a different session are rejected', () {
    final firstPool = PoolLedger(minimumBetUnits: 5);
    firstPool.join('a', isHuman: true, balanceUnits: 100);
    final secondPool = PoolLedger(minimumBetUnits: 5);
    secondPool.join('b', isHuman: true, balanceUnits: 100);
    final first = BlackjackSession(firstPool, Shoe(4));
    final second = BlackjackSession(secondPool, Shoe(4));
    expect(() => HostSessionCoordinator(first,
        decisions: SessionDecisionTimer(second)), throwsArgumentError);
  });
}
