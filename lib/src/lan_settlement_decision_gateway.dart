import 'funded_round.dart';
import 'lan_round_recovery.dart';

/// Host-owned settlement choices. Socket layer must provide authenticated seat.
/// Add Funds is only a REQUEST: no client message can mint bankroll money.
class LanSettlementDecisionGateway {
  final LanRoundRecovery recovery;
  final Map<String, (FundedRound, int, String, int)> _accepted = {};
  final Map<String, int> _requestedDeposits = {};

  LanSettlementDecisionGateway(this.recovery);

  Map<String, int> get requestedDeposits => Map.unmodifiable(_requestedDeposits);

  int submit(String seatId, String commandId, int expectedRevision,
      String decision, {int units = 0}) {
    if (seatId.isEmpty || commandId.isEmpty ||
        (decision != 'forfeitAndLeave' && decision != 'requestAddFunds') ||
        (decision == 'requestAddFunds' && units <= 0) ||
        (decision == 'forfeitAndLeave' && units != 0)) {
      throw ArgumentError('Invalid settlement decision');
    }
    final loop = recovery.currentLoop;
    final round = recovery.session.currentRound;
    if (loop == null || round == null ||
        !identical(loop.departures.fundedRound, round) ||
        !round.isSettlementPending || loop.recovery == null) {
      throw StateError('No pending recovery decision');
    }
    final key = '${seatId.length}:$seatId:$commandId';
    final previous = _accepted[key];
    if (previous != null) {
      if (!identical(previous.$1, round) || previous.$2 != expectedRevision ||
          previous.$3 != decision || previous.$4 != units) {
        throw StateError('Command ID reused with different decision');
      }
      return loop.revisions.value;
    }
    if (expectedRevision != loop.revisions.value) {
      throw StateError('Stale settlement decision');
    }
    if (!round.wagers.balances.containsKey(seatId) ||
        loop.recovery!.pendingDepartureIds.contains(seatId)) {
      throw StateError('Seat cannot make settlement decision');
    }
    if (decision == 'forfeitAndLeave') {
      loop.forfeitAndLeave(seatId);
      _requestedDeposits.remove(seatId);
    } else {
      // Host must independently verify a real deposit before calling
      // HostSettlementRecovery.addFunds. Never credit a client-declared amount.
      _requestedDeposits[seatId] = units;
      loop.revisions.advance();
    }
    _accepted[key] = (round, expectedRevision, decision, units);
    return loop.revisions.value;
  }
}
