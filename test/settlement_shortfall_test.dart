import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('insufficient pot leaves the entire settlement unchanged', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100, 'bot': 100}, potUnits: 2);
    ledger.place('a', 'a-h1', 20);
    ledger.place('b', 'b-h1', 20);
    final results = [
      const WagerResult('a', 'a-h1', WagerOutcome.blackjack),
      const WagerResult('b', 'b-h1', WagerOutcome.win),
    ];
    final before = ledger.totalUnits;
    expect(ledger.requiredSettlementTopUpUnits(results), 48);
    expect(() => ledger.settleBatch(results), throwsStateError);
    expect(ledger.totalUnits, before);
    expect(ledger.escrow, {'a-h1': 20, 'b-h1': 20});
    expect(ledger.potUnits, 2);
  });

  test('equal top-up covers all winning hands and preserves total money', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100, 'bot': 100}, potUnits: 2);
    ledger.place('a', 'a-h1', 20);
    ledger.place('b', 'b-h1', 20);
    final results = [
      const WagerResult('a', 'a-h1', WagerOutcome.blackjack),
      const WagerResult('b', 'b-h1', WagerOutcome.win),
    ];
    final before = ledger.totalUnits;
    expect(ledger.fundSettlementShortfallEqually(results), 16);
    expect(ledger.potUnits, 50);
    expect(ledger.totalUnits, before);
    expect(ledger.requiredSettlementTopUpUnits(results), 0);
    expect(ledger.settleBatch(results), {'a-h1': 50, 'b-h1': 40});
    expect(ledger.escrow, isEmpty);
    expect(ledger.potUnits, 0);
    expect(ledger.totalUnits, before);
  });

  test('rounding up keeps contributions equal and leaves remainder in pot', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100, 'c': 100}, potUnits: 0);
    ledger.place('a', 'a-h1', 5);
    final results = [const WagerResult('a', 'a-h1', WagerOutcome.win)];
    expect(ledger.requiredSettlementTopUpUnits(results), 5);
    expect(ledger.fundSettlementShortfallEqually(results), 2);
    ledger.settleBatch(results);
    expect(ledger.potUnits, 1);
  });

  test('unaffordable equal contribution charges nobody', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 0, 'c': 100}, potUnits: 0);
    ledger.place('a', 'a-h1', 5);
    final results = [const WagerResult('a', 'a-h1', WagerOutcome.win)];
    final beforeBalances = ledger.balances;
    final beforeTotal = ledger.totalUnits;
    expect(() => ledger.fundSettlementShortfallEqually(results), throwsStateError);
    expect(ledger.balances, beforeBalances);
    expect(ledger.totalUnits, beforeTotal);
    expect(ledger.escrow, contains('a-h1'));
  });

  test('invalid or incomplete results cannot trigger a contribution', () {
    final ledger = WagerLedger(balances: {'a': 100}, potUnits: 0);
    ledger.place('a', 'a-h1', 5);
    expect(() => ledger.fundSettlementShortfallEqually([]), throwsStateError);
    expect(() => ledger.fundSettlementShortfallEqually([
      const WagerResult('wrong', 'a-h1', WagerOutcome.win),
    ]), throwsArgumentError);
    expect(ledger.potUnits, 0);
  });
}
