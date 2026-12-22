import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/wager_ledger.dart';

void main() {
  test('9:1 winning side bet returns ten times stake, leaving main escrow', () {
    final ledger = WagerLedger(
      balances: {'a': 200, 'b': 200}, potUnits: 200,
    );
    ledger.place('a', 'a-main', 20);
    ledger.place('a', 'a-side', 10);
    ledger.place('b', 'b-main', 20);
    final total = ledger.totalUnits;
    final payouts = ledger.settleBatch([
      const WagerResult('a', 'a-side', WagerOutcome.sideBetWin),
    ], allowPartial: true, reserveUnits: 40);
    expect(payouts['a-side'], 100);
    expect(ledger.escrow, {'a-main': 20, 'b-main': 20});
    expect(ledger.totalUnits, total);
  });

  test('short pot requests equal contributions before 9:1 payout', () {
    final ledger = WagerLedger(
      balances: {'a': 200, 'b': 200}, potUnits: 50,
    );
    ledger.place('a', 'a-main', 10);
    ledger.place('a', 'a-side', 10);
    ledger.place('b', 'b-main', 10);
    final results = [
      const WagerResult('a', 'a-side', WagerOutcome.sideBetWin),
    ];
    // Net pot would be -40, so maintaining a reserve of 20 needs 60.
    expect(ledger.requiredSettlementTopUpUnits(results,
        allowPartial: true, reserveUnits: 20), 60);
    final total = ledger.totalUnits;
    expect(ledger.settleWithEqualFunding(results,
        allowPartial: true, reserveUnits: 20), 30);
    expect(ledger.potUnits, 20);
    expect(ledger.escrow, {'a-main': 10, 'b-main': 10});
    expect(ledger.totalUnits, total);
  });
}
