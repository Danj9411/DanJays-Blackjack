import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('host loop detects expiry, settles capped funds and cleans up', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      PlayingCard(1, Rank.ten, Suit.hearts),
      PlayingCard(2, Rank.seven, Suit.clubs),
      PlayingCard(3, Rank.nine, Suit.spades),
      PlayingCard(4, Rank.ten, Suit.diamonds),
    ]));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.markReady('p');
    var now = DateTime.utc(2026, 1, 1);
    final grace = ReconnectionGraceTracker(
        gracePeriod: const Duration(seconds: 40), clock: () => now);
    final coordinator = HostSessionCoordinator(session);
    final loop = HostGameLoop(session, coordinator, grace);
    grace.disconnect('p');
    loop.poll();
    expect(loop.departures.pending, isEmpty);
    now = now.add(const Duration(seconds: 40));
    loop.poll();
    expect(loop.departures.pending['p'], DeferredDepartureReason.expiredDisconnect);
    expect(loop.settleIfApproved(), isFalse);
    session.act('p', PlayerAction.stand);
    if (session.currentRound!.isSettlementPending) {
      loop.poll();
      final recovery = loop.recovery!;
      final amount = recovery.plan.contributions['p']!;
      expect(recovery.plan.isFundable, isTrue);
      expect(amount, lessThanOrEqualTo(session.currentRound!.wagers.balances['p']!));
      // An expired disconnect is host-authorized, not player-approved.
      expect(loop.settleIfApproved(), isTrue);
    }
    expect(session.phase, SessionPhase.roundSettled);
    final result = loop.finishIfReady();
    expect(result, isNotNull);
    expect(pool.inactiveHumanBalances.containsKey('p'), isTrue);
    expect(loop.finishIfReady(), isNull);
  });
}
