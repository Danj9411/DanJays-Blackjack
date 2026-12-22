import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('failed multi-wager operation restores balances, escrow and ownership', () {
    final ledger = WagerLedger(balances: {'a': 100, 'b': 80}, potUnits: 50);
    final total = ledger.totalUnits;
    expect(() => ledger.transaction(() {
      ledger.place('a', 'a-h1', 20);
      ledger.place('b', 'b-h1', 15);
      ledger.increase('a', 'a-h1', 10);
      throw StateError('Injected failure');
    }), throwsStateError);
    expect(ledger.balances, {'a': 100, 'b': 80});
    expect(ledger.escrow, isEmpty);
    expect(ledger.potUnits, 50);
    expect(ledger.totalUnits, total);
    // A rolled-back hand key must be reusable by its rightful owner.
    ledger.place('b', 'a-h1', 5);
    expect(ledger.escrow, {'a-h1': 5});
    expect(() => ledger.increase('a', 'a-h1', 1), throwsArgumentError);
  });

  test('failed transaction after settlement restores paid wagers and pot', () {
    final ledger = WagerLedger(balances: {'a': 100}, potUnits: 100);
    ledger.place('a', 'a-h1', 20);
    final beforeBalances = ledger.balances;
    final beforeEscrow = ledger.escrow;
    final beforePot = ledger.potUnits;
    final beforeTotal = ledger.totalUnits;
    expect(() => ledger.transaction(() {
      ledger.settleBatch([const WagerResult('a', 'a-h1', WagerOutcome.win)]);
      throw StateError('Injected failure after payout');
    }), throwsStateError);
    expect(ledger.balances, beforeBalances);
    expect(ledger.escrow, beforeEscrow);
    expect(ledger.potUnits, beforePot);
    expect(ledger.totalUnits, beforeTotal);
    expect(ledger.settle('a', 'a-h1', WagerOutcome.push), 20);
  });

  test('successful transaction commits all financial changes', () {
    final ledger = WagerLedger(balances: {'a': 100, 'b': 100}, potUnits: 40);
    final total = ledger.totalUnits;
    final result = ledger.transaction(() {
      ledger.place('a', 'a-h1', 10);
      ledger.place('b', 'b-h1', 20);
      return ledger.escrow.length;
    });
    expect(result, 2);
    expect(ledger.balances, {'a': 90, 'b': 80});
    expect(ledger.escrow, {'a-h1': 10, 'b-h1': 20});
    expect(ledger.potUnits, 40);
    expect(ledger.totalUnits, total);
  });

  test('inner transaction failure restores only inner changes when caught', () {
    final ledger = WagerLedger(balances: {'a': 100}, potUnits: 50);
    ledger.transaction(() {
      ledger.place('a', 'first', 10);
      expect(() => ledger.transaction(() {
        ledger.place('a', 'second', 20);
        throw StateError('Inner failure');
      }), throwsStateError);
      expect(ledger.escrow, {'first': 10});
    });
    expect(ledger.balances['a'], 90);
    expect(ledger.escrow, {'first': 10});
    expect(ledger.totalUnits, 150);
  });
}
