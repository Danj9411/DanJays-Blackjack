import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/wager_ledger.dart';

void main() {
  test('settlement requests enough for winnings plus reserve', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100}, potUnits: 40,
    );
    ledger.place('a', 'a-hand', 20);
    ledger.place('b', 'b-hand', 20);
    final results = [
      const WagerResult('a', 'a-hand', WagerOutcome.win),
      const WagerResult('b', 'b-hand', WagerOutcome.win),
    ];
    // Net pot after two wins: 0. Preserve a reserve of 16 units.
    expect(ledger.requiredSettlementTopUpUnits(results, reserveUnits: 16), 16);
    expect(() => ledger.settleBatch(results, reserveUnits: 16), throwsStateError);
    expect(ledger.escrow.length, 2);
    final total = ledger.totalUnits;
    expect(ledger.settleWithEqualFunding(results, reserveUnits: 16), 8);
    expect(ledger.potUnits, 16);
    expect(ledger.balances, {'a': 112, 'b': 112});
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, total);
  });

  test('unaffordable equal contribution preserves all financial state', () {
    final ledger = WagerLedger(
      balances: {'a': 25, 'b': 5}, potUnits: 20,
    );
    ledger.place('a', 'a-hand', 20);
    ledger.place('b', 'b-hand', 5);
    final results = [
      const WagerResult('a', 'a-hand', WagerOutcome.win),
      const WagerResult('b', 'b-hand', WagerOutcome.loss),
    ];
    final beforeTotal = ledger.totalUnits;
    final beforeBalances = ledger.balances;
    final beforeEscrow = ledger.escrow;
    final beforePot = ledger.potUnits;
    expect(() => ledger.settleWithEqualFunding(results, reserveUnits: 30),
        throwsStateError);
    expect(ledger.totalUnits, beforeTotal);
    expect(ledger.balances, beforeBalances);
    expect(ledger.escrow, beforeEscrow);
    expect(ledger.potUnits, beforePot);
  });

  test('rounding equal contributions retains excess in pot', () {
    final ledger = WagerLedger(
      balances: {'a': 10, 'b': 10, 'c': 10}, potUnits: 5,
    );
    ledger.place('a', 'a-hand', 1);
    final results = [const WagerResult('a', 'a-hand', WagerOutcome.push)];
    expect(ledger.requiredSettlementTopUpUnits(results, reserveUnits: 9), 4);
    expect(ledger.settleWithEqualFunding(results, reserveUnits: 9), 2);
    expect(ledger.potUnits, 11);
  });
}
