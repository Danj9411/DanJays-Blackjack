import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('multi-hand payouts and contributions commit as one transaction', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100, 'bot': 100}, potUnits: 2);
    ledger.place('a', 'split-1', 20);
    ledger.place('a', 'split-2', 20);
    ledger.place('b', 'double', 10);
    ledger.increase('b', 'double', 10);
    final results = [
      const WagerResult('a', 'split-1', WagerOutcome.win),
      const WagerResult('a', 'split-2', WagerOutcome.push),
      const WagerResult('b', 'double', WagerOutcome.win),
    ];
    final before = ledger.totalUnits;
    expect(ledger.requiredSettlementTopUpUnits(results), 38);
    expect(ledger.settleWithEqualFunding(results), 13);
    expect(ledger.potUnits, 1);
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, before);
    expect(ledger.balances, {'a': 107, 'b': 107, 'bot': 87});
    expect(() => ledger.settleWithEqualFunding(results), throwsStateError);
    expect(ledger.totalUnits, before);
  });

  test('unaffordable member leaves all balances and wagers untouched', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 0, 'bot': 100}, potUnits: 0);
    ledger.place('a', 'a-h1', 20);
    final results = [const WagerResult('a', 'a-h1', WagerOutcome.win)];
    final balancesBefore = ledger.balances;
    final escrowBefore = ledger.escrow;
    final totalBefore = ledger.totalUnits;
    expect(() => ledger.settleWithEqualFunding(results), throwsStateError);
    expect(ledger.balances, balancesBefore);
    expect(ledger.escrow, escrowBefore);
    expect(ledger.potUnits, 0);
    expect(ledger.totalUnits, totalBefore);
  });

  test('invalid and duplicate results never charge members', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100}, potUnits: 0);
    ledger.place('a', 'h1', 20);
    ledger.place('a', 'h2', 20);
    final balancesBefore = ledger.balances;
    final escrowBefore = ledger.escrow;
    expect(() => ledger.settleWithEqualFunding([
      const WagerResult('a', 'h1', WagerOutcome.win),
    ]), throwsStateError);
    expect(() => ledger.settleWithEqualFunding([
      const WagerResult('a', 'h1', WagerOutcome.win),
      const WagerResult('a', 'h1', WagerOutcome.win),
    ]), throwsArgumentError);
    expect(ledger.balances, balancesBefore);
    expect(ledger.escrow, escrowBefore);
  });

  test('insurance and blackjack settlement share one atomic batch', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100}, potUnits: 1);
    ledger.place('a', 'main', 20);
    ledger.place('a', 'insurance', 10);
    final results = [
      const WagerResult('a', 'main', WagerOutcome.loss),
      const WagerResult('a', 'insurance', WagerOutcome.insuranceWin),
    ];
    // Insurance returns 30 units; the lost main stake contributes 20.
    // Net pool loss is zero, so no additional funding is required.
    final before = ledger.totalUnits;
    expect(ledger.requiredSettlementTopUpUnits(results), 0);
    expect(ledger.settleWithEqualFunding(results), 0);
    expect(ledger.potUnits, 1);
    expect(ledger.totalUnits, before);
  });
}
