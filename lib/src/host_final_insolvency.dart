import 'funded_round.dart';
import 'settlement_recovery_plan.dart';

/// A terminal accounting report, not a payout. No balances are mutated.
/// Only use after the host has confirmed every participant has exhausted
/// their available funding or chosen Forfeit & Leave.
class HostFinalInsolvency {
  final int unpaidUnits;
  final int availableContributionUnits;
  final int originalShortfallUnits;

  const HostFinalInsolvency._(this.unpaidUnits,
      this.availableContributionUnits, this.originalShortfallUnits);

  static HostFinalInsolvency report(FundedRound round,
      Map<String, SettlementRecoveryStatus> decisions) {
    if (!round.isSettlementPending || round.settlementShortfallUnits <= 0) {
      throw StateError('No unpaid settlement exists');
    }
    final balances = round.wagers.balances;
    if (decisions.length != balances.length ||
        !decisions.keys.toSet().containsAll(balances.keys) ||
        decisions.values.any((s) => s == SettlementRecoveryStatus.active)) {
      throw StateError('Every player must have exited or expired');
    }
    final shortfall = round.settlementShortfallUnits;
    final available = balances.values.fold<int>(0, (a, b) => a + b);
    final unpaid = shortfall > available ? shortfall - available : 0;
    if (unpaid == 0) {
      throw StateError('Settlement is still fundable');
    }
    return HostFinalInsolvency._(unpaid, available, shortfall);
  }
}
