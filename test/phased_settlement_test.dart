import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/wager_ledger.dart';

void main() {
  test('side-bet phase settles while main-hand escrow stays intact', () {
    final ledger = WagerLedger(
      balances: {'a': 200, 'b': 200}, potUnits: 100,
    );
    ledger.place('a', 'a-main', 20);
    ledger.place('b', 'b-main', 20);
    ledger.place('a', 'a-side', 10);
    ledger.place('b', 'b-side', 10);
    final total = ledger.totalUnits;
    final sides = [
      const WagerResult('a', 'a-side', WagerOutcome.loss),
      const WagerResult('b', 'b-side', WagerOutcome.loss),
    ];
    expect(ledger.settleBatch(sides, reserveUnits: 40, allowPartial: true),
        {'a-side': 0, 'b-side': 0});
    expect(ledger.escrow, {'a-main': 20, 'b-main': 20});
    expect(ledger.totalUnits, total);
    final mains = [
      const WagerResult('a', 'a-main', WagerOutcome.win),
      const WagerResult('b', 'b-main', WagerOutcome.loss),
    ];
    ledger.settleBatch(mains, reserveUnits: 40);
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, total);
  });

  test('underfunded side phase charges everyone equally and leaves main escrow', () {
    final ledger = WagerLedger(
      balances: {'a': 200, 'b': 200}, potUnits: 40,
    );
    ledger.place('a', 'a-main', 10);
    ledger.place('b', 'b-main', 10);
    ledger.place('a', 'a-side', 10);
    ledger.place('b', 'b-side', 10);
    final total = ledger.totalUnits;
    final sides = [
      const WagerResult('a', 'a-side', WagerOutcome.blackjack),
      const WagerResult('b', 'b-side', WagerOutcome.loss),
    ];
    // This phase pays 25 units to a; 20 escrowed units are added to the pot.
    // Pot after the phase would be 35, so reserve 40 requires 5 more units.
    expect(ledger.requiredSettlementTopUpUnits(sides,
        reserveUnits: 40, allowPartial: true), 5);
    expect(ledger.settleWithEqualFunding(sides,
        reserveUnits: 40, allowPartial: true), 3);
    expect(ledger.potUnits, 41);
    expect(ledger.escrow, {'a-main': 10, 'b-main': 10});
    expect(ledger.totalUnits, total);
  });

  test('failed side phase leaves side and main wagers untouched', () {
    final ledger = WagerLedger(
      balances: {'a': 11, 'b': 11}, potUnits: 10,
    );
    ledger.place('a', 'a-main', 5);
    ledger.place('b', 'b-main', 5);
    ledger.place('a', 'a-side', 5);
    ledger.place('b', 'b-side', 5);
    final sides = [
      const WagerResult('a', 'a-side', WagerOutcome.win),
      const WagerResult('b', 'b-side', WagerOutcome.win),
    ];
    final before = ledger.totalUnits;
    final escrow = ledger.escrow;
    final balances = ledger.balances;
    expect(() => ledger.settleWithEqualFunding(sides,
        reserveUnits: 20, allowPartial: true), throwsStateError);
    expect(ledger.totalUnits, before);
    expect(ledger.escrow, escrow);
    expect(ledger.balances, balances);
  });

  test('partial settlement is never permitted by legacy methods by default', () {
    final ledger = WagerLedger(balances: {'a': 50}, potUnits: 20);
    ledger.place('a', 'main', 5);
    ledger.place('a', 'side', 5);
    expect(() => ledger.settleBatch([
      const WagerResult('a', 'side', WagerOutcome.loss),
    ]), throwsStateError);
    expect(ledger.escrow.length, 2);
  });
}
