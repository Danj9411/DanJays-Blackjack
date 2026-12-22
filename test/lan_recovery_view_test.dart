import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('recovery view shows funding decision, deposit and approval without changing funds', () {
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
    session.markReady('alice');
    final recovery = LanRoundRecovery(session,
        HostSessionCoordinator(session), LanReconnectPolicy());
    recovery.poll();
    final decisions = LanSettlementDecisionGateway(recovery);
    final initial = LanRecoveryView.forPlayer(recovery, decisions, 'alice');
    expect(initial.pending, isTrue);
    expect(initial.requiresFundingDecision, isTrue);
    expect(initial.approved, isFalse);
    expect(initial.requestedDepositUnits, isNull);
    expect(() => LanRecoveryView.forPlayer(recovery, decisions, 'unknown'),
        throwsArgumentError);
    final before = session.currentRound!.wagers.balances['alice'];
    decisions.submit('alice', 'fund', 0, 'requestAddFunds', units: 50);
    final requested = LanRecoveryView.forPlayer(recovery, decisions, 'alice');
    expect(requested.requestedDepositUnits, 50);
    expect(session.currentRound!.wagers.balances['alice'], before);
    decisions.confirmVerifiedDeposit('alice', 50);
    final funded = LanRecoveryView.forPlayer(recovery, decisions, 'alice');
    expect(funded.requestedDepositUnits, isNull);
    expect(funded.planFundable, isTrue);
    expect(funded.approvalRequired, isTrue);
    final units = funded.contributionUnits!;
    recovery.currentLoop!.recovery!.approveContribution('alice', units);
    final approved = LanRecoveryView.forPlayer(recovery, decisions, 'alice');
    expect(approved.approved, isTrue);
    expect(approved.approvalRequired, isFalse);
    expect(approved.waitingForOtherPlayers, isFalse);
  });
}
