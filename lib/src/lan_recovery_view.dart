import 'lan_round_recovery.dart';
import 'lan_settlement_decision_gateway.dart';

/// The host supplies an authenticated viewer ID. Never accept the viewer ID
/// from a client payload. This projection does not change balances or approvals.
class LanRecoveryView {
  final bool pending;
  final int? contributionUnits;
  final bool approvalRequired;
  final bool approved;
  final bool requiresFundingDecision;
  final int? requestedDepositUnits;
  final bool waitingForOtherPlayers;
  final bool planFundable;

  const LanRecoveryView({
    required this.pending,
    required this.contributionUnits,
    required this.approvalRequired,
    required this.approved,
    required this.requiresFundingDecision,
    required this.requestedDepositUnits,
    required this.waitingForOtherPlayers,
    required this.planFundable,
  });

  static LanRecoveryView forPlayer(LanRoundRecovery recovery,
      LanSettlementDecisionGateway decisions, String viewerId) {
    if (!recovery.session.pool.members.any((m) => m.id == viewerId)) {
      throw ArgumentError.value(viewerId, 'viewerId', 'Unknown pool member');
    }
    final loop = recovery.currentLoop;
    final controller = loop?.recovery;
    final round = recovery.session.currentRound;
    if (round == null || controller == null || !round.isSettlementPending ||
        !identical(controller.fundedRound, round)) {
      return const LanRecoveryView(
        pending: false, contributionUnits: null, approvalRequired: false,
        approved: false, requiresFundingDecision: false,
        requestedDepositUnits: null, waitingForOtherPlayers: false,
        planFundable: false,
      );
    }
    final plan = controller.plan;
    final active = controller.statusFor(viewerId).name == 'active';
    final approved = controller.isApprovedForCurrentPlan(viewerId);
    final contribution = plan.contributions[viewerId];
    final needsDecision = plan.requiresAddFundsOrForfeitAndLeave.contains(viewerId);
    return LanRecoveryView(
      pending: true,
      contributionUnits: contribution,
      approvalRequired: active && plan.isFundable && !approved,
      approved: approved,
      requiresFundingDecision: active && needsDecision,
      requestedDepositUnits: decisions.requestedDeposits[viewerId],
      waitingForOtherPlayers: plan.isFundable && approved && !controller.canCommit,
      planFundable: plan.isFundable,
    );
  }
}
