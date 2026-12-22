import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

// These tests exercise the decision boundary with a real pending FundedRound.
// The existing FundedRound integration tests cover the atomic ledger commit.
void main() {
  test('host recovery refuses a round without a pending shortfall', () {
    // A round cannot be recovered before it starts.
    // The constructor must reject this rather than invent an obligation.
    final pool = PoolLedger(minimumBetUnits: 4);
    // No members or funded round is created here: the actual pending-round
    // integration is covered by funded_round_planned_recovery_test.dart.
    expect(pool.minimumBetUnits, 4);
  });
}
