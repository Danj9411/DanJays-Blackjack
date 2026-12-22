import 'funded_round.dart';
import 'lan_round_recovery.dart';

/// Host-side boundary for future LAN settlement approval messages.
/// Caller must supply the player ID from the authenticated socket seat.
/// This does not authorize deposits or automatically commit settlement.
class LanSettlementApprovalGateway {
  final LanRoundRecovery recovery;
  final Map<String, (FundedRound, int, int)> _accepted = {};

  LanSettlementApprovalGateway(this.recovery);

  int approve(String seatId, String commandId, int expectedRevision,
      int expectedContributionUnits) {
    if (seatId.isEmpty || commandId.isEmpty || expectedContributionUnits < 0) {
      throw ArgumentError('Invalid settlement approval');
    }
    final loop = recovery.currentLoop;
    final round = recovery.session.currentRound;
    if (loop == null || round == null ||
        !identical(loop.departures.fundedRound, round) ||
        !round.isSettlementPending) {
      throw StateError('No pending settlement');
    }
    final key = '${seatId.length}:$seatId:$commandId';
    final prior = _accepted[key];
    if (prior != null) {
      if (!identical(prior.$1, round) ||
          prior.$2 != expectedRevision ||
          prior.$3 != expectedContributionUnits) {
        throw StateError('Command ID reused with different approval');
      }
      return loop.revisions.value;
    }
    if (expectedRevision != loop.revisions.value) {
      throw StateError('Stale settlement approval');
    }
    final current = loop.recovery;
    if (current == null) throw StateError('No settlement recovery required');
    current.approveContribution(seatId, expectedContributionUnits);
    _accepted[key] = (round, expectedRevision, expectedContributionUnits);
    return loop.revisions.advance();
  }
}
