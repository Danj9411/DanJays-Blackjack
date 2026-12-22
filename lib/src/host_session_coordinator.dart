import 'blackjack_session.dart';
import 'host_revision.dart';
import 'session_decision_timer.dart';
import 'session_insurance_timer.dart';

class HostPollResult {
  final bool bettingExpired;
  final int insuranceExpired;
  final bool decisionExpired;
  const HostPollResult(this.bettingExpired, this.insuranceExpired,
      this.decisionExpired);
  bool get changed => bettingExpired || insuranceExpired > 0 || decisionExpired;
}

/// Host-only operations. Share revisions with HostSessionCommands so a timeout
/// or round transition invalidates commands based on an older table state.
class HostSessionCoordinator {
  final BlackjackSession session;
  final SessionDecisionTimer decisions;
  final SessionInsuranceTimer insurance;
  final HostRevision revisions;

  HostSessionCoordinator(this.session,
      {SessionDecisionTimer? decisions, SessionInsuranceTimer? insurance,
      HostRevision? revisions})
      : decisions = decisions ?? SessionDecisionTimer(session),
        insurance = insurance ?? SessionInsuranceTimer(session),
        revisions = revisions ?? HostRevision() {
    if (!identical(this.decisions.session, session) ||
        !identical(this.insurance.session, session)) {
      throw ArgumentError('Timers must use the coordinated session');
    }
  }

  void openBetting(List<String> playerIds,
      {Duration timeout = const Duration(seconds: 20)}) {
    session.openBetting(playerIds, timeout: timeout);
    revisions.advance();
  }

  HostPollResult poll() {
    final betting = session.expireBetting();
    if (betting) revisions.advance();
    insurance.synchronize();
    decisions.synchronize();
    // A successful insurance timeout can resolve multiple independent seats.
    // Advance once for each committed decision.
    final expiredInsurance = insurance.expire();
    for (var i = 0; i < expiredInsurance; i++) {
      revisions.advance();
    }
    decisions.synchronize();
    final expiredDecision = decisions.expire();
    if (expiredDecision) revisions.advance();
    insurance.synchronize();
    return HostPollResult(betting, expiredInsurance, expiredDecision);
  }

  int fundPendingSettlement() {
    if (session.phase != SessionPhase.settlementPending) {
      throw StateError('No pending settlement to fund');
    }
    final amount = session.fundPendingSettlement();
    revisions.advance();
    insurance.synchronize();
    decisions.synchronize();
    return amount;
  }

  void completeRound() {
    session.completeRound();
    revisions.advance();
    insurance.synchronize();
    decisions.synchronize();
  }
}
