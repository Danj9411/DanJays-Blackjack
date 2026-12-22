import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('expired disconnected player contributes available funds, rest split', () {
    final plan = SettlementRecoveryPlan.calculate(320, [
      const SettlementRecoveryMember('p1', 200),
      const SettlementRecoveryMember('p2', 200),
      const SettlementRecoveryMember('p3', 32,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      const SettlementRecoveryMember('p4', 200),
    ]);
    expect(plan.contributions, {'p1': 96, 'p2': 96, 'p3': 32, 'p4': 96});
    expect(plan.isFundable, isTrue);
  });

  test('Forfeit & Leave redistributes remainder without ordinary Color Up', () {
    final plan = SettlementRecoveryPlan.calculate(320, [
      const SettlementRecoveryMember('p1', 200),
      const SettlementRecoveryMember('p2', 40,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      const SettlementRecoveryMember('p3', 32,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      const SettlementRecoveryMember('p4', 200),
    ]);
    expect(plan.contributions, {'p1': 124, 'p2': 40, 'p3': 32, 'p4': 124});
    expect(plan.isFundable, isTrue);
  });

  test('active player with insufficient funds must choose Add Funds or Forfeit & Leave', () {
    final plan = SettlementRecoveryPlan.calculate(80, [
      const SettlementRecoveryMember('a', 20),
      const SettlementRecoveryMember('b', 100),
    ]);
    expect(plan.contributions, {'a': 40, 'b': 40});
    expect(plan.requiresAddFundsOrForfeitAndLeave, {'a'});
    expect(plan.isFundable, isFalse);
  });

  test('multiple exhausted players and no remaining players cannot invent funds', () {
    final plan = SettlementRecoveryPlan.calculate(100, [
      const SettlementRecoveryMember('a', 12,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      const SettlementRecoveryMember('b', 8,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
    ]);
    expect(plan.contributions, {'a': 12, 'b': 8});
    expect(plan.uncoveredUnits, 80);
    expect(plan.isFundable, isFalse);
    final empty = SettlementRecoveryPlan.calculate(100, []);
    expect(empty.uncoveredUnits, 100);
  });

  test('rounding stays in quarter units with no overcollection', () {
    final plan = SettlementRecoveryPlan.calculate(10, [
      const SettlementRecoveryMember('a', 100),
      const SettlementRecoveryMember('b', 100),
      const SettlementRecoveryMember('c', 100),
    ]);
    expect(plan.contributions.values.reduce((a, b) => a + b), 10);
    expect(plan.contributions, {'a': 4, 'b': 4, 'c': 2});
    expect(plan.isFundable, isTrue);
  });

  test('invalid balances and duplicate players are rejected', () {
    expect(() => SettlementRecoveryPlan.calculate(-1, []), throwsArgumentError);
    expect(() => SettlementRecoveryPlan.calculate(1, [
      const SettlementRecoveryMember('a', 1),
      const SettlementRecoveryMember('a', 1),
    ]), throwsArgumentError);
  });
}
