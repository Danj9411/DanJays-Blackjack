import 'funded_round.dart';
import 'settlement_recovery_plan.dart';

/// Host-only decision boundary for a single pending settlement phase.
/// Connection identity must be verified by the caller before invoking player
/// decisions. A new instance is required for each pending settlement phase.
class HostSettlementRecovery {
  final FundedRound fundedRound;
  final Map<String, SettlementRecoveryStatus> _statuses = {};
  final Map<String, int> _approved = {};
  bool _completed = false;

  HostSettlementRecovery(this.fundedRound) {
    if (!fundedRound.isSettlementPending ||
        fundedRound.settlementShortfallUnits <= 0) {
      throw StateError('No pending settlement shortfall');
    }
  }

  bool get isCompleted => _completed;
  Set<String> get pendingDepartureIds => Set.unmodifiable(_statuses.entries
      .where((e) => e.value != SettlementRecoveryStatus.active)
      .map((e) => e.key));

  /// Read-only status for authenticated, player-specific recovery views.
  SettlementRecoveryStatus statusFor(String playerId) {
    _checkPlayer(playerId);
    return _statuses[playerId] ?? SettlementRecoveryStatus.active;
  }

  /// An approval is only valid for the current contribution plan.
  bool isApprovedForCurrentPlan(String playerId) {
    _checkPlayer(playerId);
    if (_completed || !fundedRound.isSettlementPending ||
        fundedRound.settlementShortfallUnits <= 0) {
      return false;
    }
    final current = plan;
    return current.isFundable &&
        statusFor(playerId) == SettlementRecoveryStatus.active &&
        _approved[playerId] == current.contributions[playerId];
  }

  void _ensurePending() {
    if (_completed || !fundedRound.isSettlementPending ||
        fundedRound.settlementShortfallUnits <= 0) {
      throw StateError('Recovery phase is no longer pending');
    }
  }

  void _checkPlayer(String playerId) {
    if (!fundedRound.wagers.balances.containsKey(playerId)) {
      throw ArgumentError.value(playerId, 'playerId');
    }
  }

  SettlementRecoveryPlan get plan {
    _ensurePending();
    return SettlementRecoveryPlan.calculate(
      fundedRound.settlementShortfallUnits,
      [for (final entry in fundedRound.wagers.balances.entries)
        SettlementRecoveryMember(entry.key, entry.value,
            status: _statuses[entry.key] ?? SettlementRecoveryStatus.active)],
    );
  }

  /// Called only after the host has verified that grace actually expired.
  /// Does not debit money until the final atomic settlement.
  void expireDisconnectedPlayer(String playerId) {
    _ensurePending();
    _checkPlayer(playerId);
    if (_statuses[playerId] == SettlementRecoveryStatus.forfeitAndLeave) {
      throw StateError('Player already chose Forfeit & Leave');
    }
    if (_statuses[playerId] == SettlementRecoveryStatus.disconnectedGraceExpired) {
      return;
    }
    _statuses[playerId] = SettlementRecoveryStatus.disconnectedGraceExpired;
    _approved.clear();
  }

  /// Explicit Forfeit & Leave, NOT normal Color Up. Seat removal and any pot
  /// share transfer must occur only after settlement in a later host step.
  void forfeitAndLeave(String playerId) {
    _ensurePending();
    _checkPlayer(playerId);
    if (_statuses[playerId] != null) {
      throw StateError('Player already departed or disconnected');
    }
    _statuses[playerId] = SettlementRecoveryStatus.forfeitAndLeave;
    _approved.clear();
  }

  /// An explicit external bankroll deposit. This is NOT a settlement debit.
  /// The caller must verify that the deposit was actually authorized/received.
  void addFunds(String playerId, int units) {
    _ensurePending();
    _checkPlayer(playerId);
    if (_statuses.containsKey(playerId)) {
      throw StateError('Inactive player cannot add funds');
    }
    if (units <= 0) {
      throw ArgumentError.value(units, 'units');
    }
    fundedRound.addFundsForSettlement(playerId, units);
    _approved.clear();
  }

  /// Approval applies to the CURRENT computed obligation only. Any changed
  /// status or deposit invalidates all prior approvals.
  void approveContribution(String playerId, int expectedUnits) {
    _ensurePending();
    _checkPlayer(playerId);
    if (_statuses.containsKey(playerId)) {
      throw StateError('Inactive contributions are host-authorized');
    }
    final current = plan;
    if (!current.isFundable ||
        current.contributions[playerId] != expectedUnits) {
      throw StateError('Obligation changed or requires recovery decision');
    }
    _approved[playerId] = expectedUnits;
  }

  bool get canCommit {
    final current = plan;
    if (!current.isFundable) {
      return false;
    }
    for (final entry in current.contributions.entries) {
      if ((_statuses[entry.key] ?? SettlementRecoveryStatus.active) ==
              SettlementRecoveryStatus.active &&
          _approved[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  /// Atomic ledger funding/payout. Never charge a player twice.
  void commit() {
    _ensurePending();
    if (!canCommit) {
      throw StateError('Missing approvals or unfunded recovery');
    }
    final contributions = plan.contributions;
    fundedRound.fundPendingSettlementWithPlan(contributions);
    _completed = true;
  }
}
