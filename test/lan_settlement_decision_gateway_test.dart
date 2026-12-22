import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('Add Funds request never changes bankroll or approves settlement', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.hearts),
      const PlayingCard(2, Rank.seven, Suit.hearts),
      const PlayingCard(3, Rank.nine, Suit.hearts),
      const PlayingCard(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['alice']);
    session.submitBet('alice', 5);
    session.submitSideBet('alice', 5);
    final funded = session.markReady('alice')!;
    final recovery = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    recovery.poll();
    final gateway = LanSettlementDecisionGateway(recovery);
    final balance = funded.wagers.balances['alice'];
    final pot = pool.potUnits;
    expect(() => gateway.submit('alice', 'invalid', 0, 'requestAddFunds'),
        throwsArgumentError);
    final revision = gateway.submit('alice', 'deposit-1', 0,
        'requestAddFunds', units: 50);
    expect(revision, 1);
    expect(gateway.requestedDeposits, {'alice': 50});
    expect(gateway.submit('alice', 'deposit-1', 0,
        'requestAddFunds', units: 50), revision);
    expect(() => gateway.submit('alice', 'deposit-1', 0,
        'requestAddFunds', units: 100), throwsStateError);
    expect(() => gateway.submit('alice', 'stale', 0,
        'requestAddFunds', units: 50), throwsStateError);
    expect(funded.wagers.balances['alice'], balance);
    expect(pool.potUnits, pot);
    expect(recovery.currentLoop!.settleIfApproved(), isFalse);
  });

  test('Forfeit and Leave is host-scheduled only once', () {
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
    final funded = session.markReady('alice')!;
    final recovery = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    recovery.poll();
    final gateway = LanSettlementDecisionGateway(recovery);
    final escrow = Map<String, int>.of(funded.wagers.escrow);
    final revision = gateway.submit('alice', 'leave', 0, 'forfeitAndLeave');
    expect(revision, 1);
    expect(gateway.submit('alice', 'leave', 0, 'forfeitAndLeave'), revision);
    expect(recovery.currentLoop!.departures.pending['alice'],
        DeferredDepartureReason.forfeitAndLeave);
    expect(funded.wagers.escrow, escrow);
    expect(pool.members.length, 1);
    expect(() => gateway.submit('alice', 'leave-again', revision,
        'forfeitAndLeave'), throwsStateError);
    expect(funded.isSettlementPending, isTrue);
  });
}
