import 'blackjack_session.dart';
import 'session_decision_timer.dart';
import 'session_insurance_timer.dart';

/// Result of a single host poll. Polling is synchronous and host-authoritative.
class HostPollResult {
  final bool bettingExpired;
  final int insuranceExpired;
  final bool decisionExpired;
  const HostPollResult(this.bettingExpired, this.insuranceExpired,
      this.decisionExpired);

  bool get changed => bettingExpired || insuranceExpired > 0 || decisionExpired;
}

/// Coordinates existing session deadlines and host-only lifecycle operations.
/// No client can trigger settlement funding or round closure through a player
/// command. The host must call poll regularly and retain this coordinator.
class HostSessionCoordinator {
  final BlackjackSession session;
  final SessionDecisionTimer decisions;
  final SessionInsuranceTimer insurance;

  HostSessionCoordinator(this.session,
      {SessionDecisionTimer? decisions, SessionInsuranceTimer? insurance})
      : decisions = decisions ?? SessionDecisionTimer(session),
        insurance = insurance ?? SessionInsuranceTimer(session) {
    if (!identical(this.decisions.session, session) ||
        !identical(this.insurance.session, session)) {
      throw ArgumentError('Timers must use the coordinated session');
    }
  }

  void openBetting(List<String> playerIds,
      {Duration timeout = const Duration(seconds: 20)}) {
    session.openBetting(playerIds, timeout: timeout);
  }

  /// Resolve only deadlines that have actually expired. Repeated polls do not
  /// repeat an accepted timeout action or create insurance wagers.
  HostPollResult poll() {
    final betting = session.expireBetting();
    insurance.synchronize();
    decisions.synchronize();
    final expiredInsurance = insurance.expire();
    decisions.synchronize();
    final expiredDecision = decisions.expire();
    insurance.synchronize();
    return HostPollResult(betting, expiredInsurance, expiredDecision);
  }

  /// Funding remains an explicit host decision; never auto-charge players.
  int fundPendingSettlement() {
    if (session.phase != SessionPhase.settlementPending) {
      throw StateError('No pending settlement to fund');
    }
    final amount = session.fundPendingSettlement();
    insurance.synchronize();
    decisions.synchronize();
    return amount;
  }

  void completeRound() {
    session.completeRound();
    insurance.synchronize();
    decisions.synchronize();
  }
}
