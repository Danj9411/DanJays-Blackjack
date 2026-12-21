import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

void main() {
  test('two split hands with separate escrow settle in one batch', () {
    final ledger = WagerLedger(balances: {'p': 100}, potUnits: 100);
    final before = ledger.totalUnits;
    ledger.place('p', 'p-h1', 10);
    ledger.place('p', 'p-h2', 10);
    final payouts = ledger.settleBatch([
      const WagerResult('p', 'p-h1', WagerOutcome.win),
      const WagerResult('p', 'p-h2', WagerOutcome.loss),
    ]);
    expect(payouts['p-h1'], 20);
    expect(payouts['p-h2'], 0);
    expect(ledger.balances['p'], 100);
    expect(ledger.potUnits, 100);
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, before);
  });

  test('double-down increased stake settles at full doubled value', () {
    final ledger = WagerLedger(balances: {'p': 100}, potUnits: 100);
    ledger.place('p', 'p-h1', 10);
    ledger.increase('p', 'p-h1', 10);
    final payouts = ledger.settleBatch([
      const WagerResult('p', 'p-h1', WagerOutcome.win),
    ]);
    expect(payouts['p-h1'], 40);
    expect(ledger.balances['p'], 120);
    expect(ledger.potUnits, 80);
  });
}
