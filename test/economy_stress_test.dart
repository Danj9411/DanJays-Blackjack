import 'dart:math';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('randomized atomic settlements conserve funds across all outcomes', () {
    final random = Random(20261221);
    final outcomes = WagerOutcome.values;
    for (var iteration = 0; iteration < 500; iteration++) {
      final members = 2 + random.nextInt(6);
      final initialBalances = <String, int>{
        for (var i = 0; i < members; i++) 'p$i': 100 + random.nextInt(300),
      };
      final ledger = WagerLedger(
        balances: initialBalances,
        potUnits: random.nextInt(60),
      );
      final results = <WagerResult>[];
      for (var i = 0; i < members; i++) {
        final id = 'p$i';
        final hands = 1 + random.nextInt(3);
        for (var h = 0; h < hands; h++) {
          final key = '$id-h$h';
          final stake = 1 + random.nextInt(12);
          ledger.place(id, key, stake);
          if (random.nextBool()) {
            ledger.increase(id, key, stake);
          }
          results.add(WagerResult(id, key, outcomes[random.nextInt(outcomes.length)]));
        }
      }
      final totalBefore = ledger.totalUnits;
      final balancesBefore = ledger.balances;
      final escrowBefore = ledger.escrow;
      final potBefore = ledger.potUnits;
      final shortfall = ledger.requiredSettlementTopUpUnits(results);
      final contribution = (shortfall + members - 1) ~/ members;
      final affordable = balancesBefore.values.every((v) => v >= contribution);
      if (affordable) {
        expect(ledger.settleWithEqualFunding(results), contribution,
            reason: 'Iteration $iteration');
        expect(ledger.escrow, isEmpty);
        expect(ledger.potUnits, greaterThanOrEqualTo(0));
        expect(ledger.balances.values.every((v) => v >= 0), isTrue);
        expect(ledger.totalUnits, totalBefore);
        expect(() => ledger.settleWithEqualFunding(results), throwsStateError);
      } else {
        expect(() => ledger.settleWithEqualFunding(results), throwsStateError);
        expect(ledger.balances, balancesBefore);
        expect(ledger.escrow, escrowBefore);
        expect(ledger.potUnits, potBefore);
        expect(ledger.totalUnits, totalBefore);
      }
    }
  });

  test('rejected duplicate and foreign results never mutate escrow', () {
    final ledger = WagerLedger(
      balances: {'a': 100, 'b': 100}, potUnits: 0);
    ledger.place('a', 'a-1', 20);
    ledger.place('b', 'b-1', 20);
    final before = ledger.totalUnits;
    final escrow = ledger.escrow;
    expect(() => ledger.settleWithEqualFunding([
      const WagerResult('a', 'a-1', WagerOutcome.win),
      const WagerResult('a', 'a-1', WagerOutcome.win),
    ]), throwsArgumentError);
    expect(() => ledger.settleWithEqualFunding([
      const WagerResult('b', 'a-1', WagerOutcome.win),
      const WagerResult('b', 'b-1', WagerOutcome.win),
    ]), throwsArgumentError);
    expect(ledger.totalUnits, before);
    expect(ledger.escrow, escrow);
  });
}
