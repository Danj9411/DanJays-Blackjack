import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('two disconnects in one round are queued once and preserve wagers', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      card(1, Rank.ten, Suit.hearts), card(2, Rank.nine, Suit.clubs),
      card(3, Rank.seven, Suit.spades), card(4, Rank.eight, Suit.diamonds),
      card(5, Rank.six, Suit.hearts), card(6, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['a', 'b']);
    session.submitBet('a', 5);
    session.submitBet('b', 5);
    expect(session.markReady('a'), isNull);
    final funded = session.markReady('b')!;
    final originalEscrow = Map<String, int>.of(funded.wagers.escrow);
    final departures = HostDeferredDepartures(funded);
    final revisions = HostRevision();
    var now = DateTime.utc(2026, 1, 1);
    final grace = ReconnectionGraceTracker(
      gracePeriod: const Duration(seconds: 40), clock: () => now);
    final expiry = HostDisconnectExpiry(grace, departures, revisions);
    grace.disconnect('a');
    grace.disconnect('b');
    now = now.add(const Duration(seconds: 40));
    expect(expiry.poll().toSet(), {'a', 'b'});
    expect(departures.pending.keys.toSet(), {'a', 'b'});
    expect(expiry.poll(), isEmpty);
    expect(funded.wagers.escrow, originalEscrow);
    expect(pool.members.length, 2);
    expect(() => departures.applyAfterRound(), throwsStateError);
  });

  test('several Forfeit & Leave choices cascade without double collection', () {
    final plan = SettlementRecoveryPlan.calculate(320, [
      const SettlementRecoveryMember('a', 200),
      const SettlementRecoveryMember('b', 40,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      const SettlementRecoveryMember('c', 32,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      const SettlementRecoveryMember('d', 200),
    ]);
    expect(plan.contributions, {'a': 124, 'b': 40, 'c': 32, 'd': 124});
    expect(plan.isFundable, isTrue);
    final pool = PoolLedger(minimumBetUnits: 5);
    for (final id in ['a', 'b', 'c', 'd']) {
      pool.join(id, isHuman: true, balanceUnits: 100);
    }
    final totalBefore = pool.potUnits +
        pool.members.fold<int>(0, (sum, m) => sum + m.balanceUnits);
    pool.deactivateAfterSettlement('b', forfeitAndLeave: true);
    pool.deactivateAfterSettlement('c', forfeitAndLeave: true);
    expect(pool.inactiveHumanBalances['b'], 0);
    expect(pool.inactiveHumanBalances['c'], 0);
    expect(pool.potUnits +
        pool.members.fold<int>(0, (sum, m) => sum + m.balanceUnits), totalBefore);
    expect(() => pool.deactivateAfterSettlement('b', forfeitAndLeave: true),
        throwsArgumentError);
  });

  test('everyone exhausted leaves an unpaid shortfall, not invented money', () {
    final plan = SettlementRecoveryPlan.calculate(100, [
      const SettlementRecoveryMember('a', 12,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      const SettlementRecoveryMember('b', 8,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
    ]);
    expect(plan.contributions, {'a': 12, 'b': 8});
    expect(plan.uncoveredUnits, 80);
    expect(plan.isFundable, isFalse);
    expect(plan.contributions.values.fold<int>(0, (a, b) => a + b) +
        plan.uncoveredUnits, plan.shortfallUnits);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.deactivateAfterSettlement('a', forfeitAndLeave: true);
    final unchanged = pool.potUnits;
    expect(() => pool.close(), throwsStateError);
    expect(pool.potUnits, unchanged);
    expect(pool.isClosed, isFalse);
  });

  test('settled round closes and next round opens with preserved finances', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      card(1, Rank.ten, Suit.hearts), card(2, Rank.seven, Suit.clubs),
      card(3, Rank.nine, Suit.spades), card(4, Rank.ten, Suit.diamonds),
      card(5, Rank.ten, Suit.clubs), card(6, Rank.seven, Suit.hearts),
      card(7, Rank.nine, Suit.diamonds), card(8, Rank.ten, Suit.spades),
    ]));
    session.openBetting(['a']);
    session.submitBet('a', 5);
    final first = session.markReady('a')!;
    session.act('a', PlayerAction.stand);
    expect(first.isSettled, isTrue);
    session.completeRound();
    expect(session.completedRounds, 1);
    expect(pool.isBetting, isFalse);
    if (pool.needsReplenishment) {
      pool.replenish();
    }
    session.openBetting(['a']);
    session.submitBet('a', 5);
    final second = session.markReady('a')!;
    expect(identical(first, second), isFalse);
    expect(session.completedRounds, 1);
    expect(second.wagers.escrow.isNotEmpty, isTrue);
  });
}
