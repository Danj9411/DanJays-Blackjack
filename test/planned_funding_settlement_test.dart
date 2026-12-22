import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  WagerLedger setup() {
    final ledger = WagerLedger(balances: {
      'p1': 200, 'p2': 200, 'p3': 32, 'p4': 200,
    }, potUnits: 80);
    ledger.place('p1', 'side', 40);
    return ledger;
  }

  const results = [WagerResult('p1', 'side', WagerOutcome.sideBetWin)];

  test('planned partial disconnected contribution settles atomically', () {
    final ledger = setup();
    final before = ledger.totalUnits;
    final shortfall = ledger.requiredSettlementTopUpUnits(results);
    expect(shortfall, 280);
    final plan = SettlementRecoveryPlan.calculate(shortfall, [
      SettlementRecoveryMember('p1', ledger.balances['p1']!),
      SettlementRecoveryMember('p2', ledger.balances['p2']!),
      SettlementRecoveryMember('p3', ledger.balances['p3']!,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      SettlementRecoveryMember('p4', ledger.balances['p4']!),
    ]);
    expect(plan.isFundable, isTrue);
    expect(plan.contributions['p3'], 32);
    final payouts = ledger.settleWithPlannedFunding(results, plan.contributions);
    expect(payouts['side'], 400);
    expect(ledger.potUnits, 0);
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, before);
    expect(ledger.balances['p3'], 0);
    // The first settlement consumed the escrow. A replay is rejected as an
    // invalid settlement state, without charging or paying anyone again.
    final settledBalances = Map<String, int>.of(ledger.balances);
    expect(() => ledger.settleWithPlannedFunding(results, plan.contributions),
        throwsA(isA<StateError>()));
    expect(ledger.balances, settledBalances);
    expect(ledger.potUnits, 0);
    expect(ledger.totalUnits, before);
  });

  test('insufficient planned funding rolls back all balances and escrow', () {
    final ledger = setup();
    final before = ledger.totalUnits;
    final balances = Map<String, int>.of(ledger.balances);
    final escrow = Map<String, int>.of(ledger.escrow);
    expect(() => ledger.settleWithPlannedFunding(results,
        {'p1': 100, 'p2': 100, 'p3': 32}), throwsStateError);
    expect(ledger.balances, balances);
    expect(ledger.escrow, escrow);
    expect(ledger.potUnits, 80);
    expect(ledger.totalUnits, before);
  });

  test('overdraft and invented participant cannot charge anyone', () {
    final ledger = setup();
    final balances = Map<String, int>.of(ledger.balances);
    expect(() => ledger.settleWithPlannedFunding(results,
        {'p3': 280}), throwsStateError);
    expect(() => ledger.settleWithPlannedFunding(results,
        {'unknown': 280}), throwsArgumentError);
    expect(ledger.balances, balances);
    expect(ledger.escrow, {'side': 40});
  });

  test('Forfeit & Leave plan can fund payout but does not remove seats', () {
    final ledger = setup();
    final shortfall = ledger.requiredSettlementTopUpUnits(results);
    final plan = SettlementRecoveryPlan.calculate(shortfall, [
      SettlementRecoveryMember('p1', ledger.balances['p1']!),
      const SettlementRecoveryMember('p2', 40,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      SettlementRecoveryMember('p3', ledger.balances['p3']!,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      SettlementRecoveryMember('p4', ledger.balances['p4']!),
    ]);
    expect(plan.isFundable, isTrue);
    ledger.settleWithPlannedFunding(results, plan.contributions);
    expect(ledger.potUnits, 0);
    // Departure/identity persistence is a separate host lifecycle operation.
    expect(ledger.balances.containsKey('p2'), isTrue);
  });
}
