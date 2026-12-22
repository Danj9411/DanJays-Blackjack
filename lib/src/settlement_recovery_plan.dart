/// Settlement funding is planned in integer quarter-dollar units.
/// This planner NEVER debits bankrolls or pays wagers. The host must collect
/// explicit approvals, then commit the complete plan atomically in the ledger.
///
/// 'Forfeit & Leave' is NOT ordinary Color Up: ordinary Color Up pays a share
/// of the pot to a departing player; forfeiture contributes available bankroll
/// toward a pending settlement and removes future participation.
enum SettlementRecoveryStatus {
  active,
  disconnectedGraceExpired,
  forfeitAndLeave,
}

class SettlementRecoveryMember {
  final String playerId;
  final int availableUnits;
  final SettlementRecoveryStatus status;
  const SettlementRecoveryMember(this.playerId, this.availableUnits,
      {this.status = SettlementRecoveryStatus.active});
}

class SettlementRecoveryPlan {
  final Map<String, int> contributions;
  final Set<String> requiresAddFundsOrForfeitAndLeave;
  final int shortfallUnits;
  final int uncoveredUnits;

  const SettlementRecoveryPlan._(this.contributions,
      this.requiresAddFundsOrForfeitAndLeave,
      this.shortfallUnits, this.uncoveredUnits);

  bool get isFundable => uncoveredUnits == 0 &&
      requiresAddFundsOrForfeitAndLeave.isEmpty;
  bool get hasNoRemainingPlayers => contributions.isEmpty ||
      requiresAddFundsOrForfeitAndLeave.isEmpty && uncoveredUnits > 0;

  /// Recompute from the current participant balances/statuses after each
  /// Add Funds or Forfeit & Leave choice. No prior contribution is charged
  /// by this planner, preventing double debits during cascading decisions.
  static SettlementRecoveryPlan calculate(int shortfallUnits,
      List<SettlementRecoveryMember> members) {
    if (shortfallUnits < 0) {
      throw ArgumentError.value(shortfallUnits, 'shortfallUnits');
    }
    final ids = <String>{};
    for (final member in members) {
      if (member.playerId.isEmpty || member.availableUnits < 0 ||
          !ids.add(member.playerId)) {
        throw ArgumentError('Invalid or duplicate recovery participant');
      }
    }
    if (members.isEmpty) {
      return SettlementRecoveryPlan._(
          const {}, const {}, shortfallUnits, shortfallUnits);
    }

    final contributions = <String, int>{for (final m in members) m.playerId: 0};
    var remaining = shortfallUnits;
    var eligible = members.toList();
    // Equal allocation, with automatic caps for expired disconnects and
    // players who explicitly chose Forfeit & Leave. Active players are never
    // silently capped: insufficient funds require an explicit choice.
    while (remaining > 0 && eligible.isNotEmpty) {
      final each = (remaining + eligible.length - 1) ~/ eligible.length;
      final capped = eligible.where((m) =>
          m.status != SettlementRecoveryStatus.active &&
          m.availableUnits - contributions[m.playerId]! < each).toList();
      if (capped.isEmpty) {
        // Allocate any rounding remainder deterministically in seat order.
        for (final member in eligible) {
          final payment = remaining < each ? remaining : each;
          contributions[member.playerId] = contributions[member.playerId]! + payment;
          remaining -= payment;
        }
        break;
      }
      for (final member in capped) {
        final payment = member.availableUnits - contributions[member.playerId]!;
        contributions[member.playerId] = contributions[member.playerId]! + payment;
        remaining -= payment;
      }
      final cappedIds = capped.map((m) => m.playerId).toSet();
      eligible = eligible.where((m) => !cappedIds.contains(m.playerId)).toList();
    }
    final blocked = <String>{};
    for (final member in members) {
      if (member.status == SettlementRecoveryStatus.active &&
          contributions[member.playerId]! > member.availableUnits) {
        blocked.add(member.playerId);
      }
    }
    return SettlementRecoveryPlan._(
      Map.unmodifiable(contributions), Set.unmodifiable(blocked),
      shortfallUnits, remaining);
  }
}
