import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('host verifies deposit once; client request alone changes no funds', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 28);
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.hearts),
      const PlayingCard(2, Rank.seven, Suit.hearts),
      const PlayingCard(3, Rank.nine, Suit.hearts),
      const PlayingCard(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['alice']);
    session.submitBet('alice', 5);
    session.submitSideBet('alice', 5);
    final round = session.markReady('alice')!;
    final bridge = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    bridge.poll();
    final decisions = LanSettlementDecisionGateway(bridge);
    final before = round.wagers.balances['alice']!;
    final potBefore = pool.potUnits;
    expect(() => decisions.confirmVerifiedDeposit('alice', 50), throwsStateError);
    decisions.submit('alice', 'request-1', 0, 'requestAddFunds', units: 50);
    expect(round.wagers.balances['alice'], before);
    expect(pool.potUnits, potBefore);
    expect(() => decisions.confirmVerifiedDeposit('alice', 49), throwsStateError);
    expect(round.wagers.balances['alice'], before);
    final revision = decisions.confirmVerifiedDeposit('alice', 50);
    expect(revision, 2);
    expect(round.wagers.balances['alice'], before + 50);
    expect(decisions.requestedDeposits, isEmpty);
    expect(() => decisions.confirmVerifiedDeposit('alice', 50), throwsStateError);
    expect(round.wagers.balances['alice'], before + 50);
    expect(pool.potUnits, potBefore);
    // The added bankroll makes the previously blocked contribution affordable,
    // but it does not authorize the settlement automatically.
    expect(bridge.currentLoop!.recovery!.plan.isFundable, isTrue);
    expect(bridge.currentLoop!.settleIfApproved(), isFalse);
  });

  test('Forfeit and Leave cancels unconfirmed Add Funds request', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 28);
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.hearts),
      const PlayingCard(2, Rank.seven, Suit.hearts),
      const PlayingCard(3, Rank.nine, Suit.hearts),
      const PlayingCard(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['alice']);
    session.submitBet('alice', 5);
    session.submitSideBet('alice', 5);
    final round = session.markReady('alice')!;
    final bridge = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    bridge.poll();
    final decisions = LanSettlementDecisionGateway(bridge);
    final balance = round.wagers.balances['alice'];
    decisions.submit('alice', 'fund', 0, 'requestAddFunds', units: 50);
    decisions.submit('alice', 'leave', 1, 'forfeitAndLeave');
    expect(decisions.requestedDeposits, isEmpty);
    expect(() => decisions.confirmVerifiedDeposit('alice', 50), throwsStateError);
    expect(round.wagers.balances['alice'], balance);
    expect(bridge.currentLoop!.departures.pending['alice'],
        DeferredDepartureReason.forfeitAndLeave);
  });
}
