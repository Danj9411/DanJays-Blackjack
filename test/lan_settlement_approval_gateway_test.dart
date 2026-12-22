import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('seat-bound approval rejects stale and changed replay without charging', () {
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
    final bridge = LanRoundRecovery(session, HostSessionCoordinator(session),
        LanReconnectPolicy());
    bridge.poll();
    final gateway = LanSettlementApprovalGateway(bridge);
    final before = funded.wagers.balances['alice'];
    expect(() => gateway.approve('alice', 'bad', 0, 34), throwsStateError);
    expect(() => gateway.approve('bob', 'other', 0, 35), throwsArgumentError);
    expect(funded.wagers.balances['alice'], before);
    final revision = gateway.approve('alice', 'approve-1', 0, 35);
    expect(revision, 1);
    expect(gateway.approve('alice', 'approve-1', 0, 35), revision);
    expect(() => gateway.approve('alice', 'approve-1', 0, 34), throwsStateError);
    expect(() => gateway.approve('alice', 'approve-2', 0, 35), throwsStateError);
    expect(funded.wagers.balances['alice'], before);
    expect(bridge.currentLoop!.settleIfApproved(), isTrue);
    expect(funded.areSideBetsSettled, isTrue);
    expect(() => gateway.approve('alice', 'approve-3', revision, 35),
        throwsStateError);
  });
}
