import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/wager_ledger.dart';

void main() {
  test('total units include outstanding escrow exactly once', () {
    final ledger = WagerLedger(balances: {'p1': 50}, potUnits: 30);
    ledger.place('p1', 'h0', 20);
    expect(ledger.balances['p1'], 30);
    expect(ledger.escrow['h0'], 20);
    expect(ledger.totalUnits, 80);
  });

  test('win transfers profit from pool and conserves all units', () {
    final ledger = WagerLedger(balances: {'p1': 100}, potUnits: 100);
    final initial = ledger.totalUnits;
    ledger.place('p1', 'h0', 20);
    expect(ledger.balances['p1'], 80);
    expect(ledger.escrow['h0'], 20);
    expect(ledger.totalUnits, initial);
    expect(ledger.settle('p1', 'h0', WagerOutcome.win), 40);
    expect(ledger.balances['p1'], 120);
    expect(ledger.potUnits, 80);
    expect(ledger.totalUnits, initial);
  });

  test('loss, push, blackjack and surrender conserve units', () {
    for (final outcome in WagerOutcome.values) {
      final ledger = WagerLedger(balances: {'p1': 100}, potUnits: 200);
      final before = ledger.totalUnits;
      ledger.place('p1', 'h0', 5);
      ledger.settle('p1', 'h0', outcome);
      expect(ledger.totalUnits, before, reason: '$outcome');
      expect(ledger.escrow, isEmpty);
    }
  });

  test('blackjack and surrender round fractional quarters down', () {
    final blackjack = WagerLedger(balances: {'p': 10}, potUnits: 100);
    blackjack.place('p', 'h', 5);
    expect(blackjack.settle('p', 'h', WagerOutcome.blackjack), 12);
    final surrender = WagerLedger(balances: {'p': 10}, potUnits: 100);
    surrender.place('p', 'h', 5);
    expect(surrender.settle('p', 'h', WagerOutcome.surrender), 2);
  });

  test('double stake moves into escrow and settles once', () {
    final ledger = WagerLedger(balances: {'p': 100}, potUnits: 100);
    final before = ledger.totalUnits;
    ledger.place('p', 'h', 10);
    ledger.increase('p', 'h', 10);
    expect(ledger.escrow['h'], 20);
    expect(ledger.settle('p', 'h', WagerOutcome.push), 20);
    expect(ledger.totalUnits, before);
    expect(() => ledger.settle('p', 'h', WagerOutcome.push), throwsArgumentError);
  });

  test('insufficient pool rejects payout without mutating ledger', () {
    final ledger = WagerLedger(balances: {'p': 100}, potUnits: 0);
    ledger.place('p', 'h', 20);
    final before = ledger.totalUnits;
    expect(() => ledger.settle('p', 'h', WagerOutcome.win), throwsStateError);
    expect(ledger.escrow['h'], 20);
    expect(ledger.balances['p'], 80);
    expect(ledger.potUnits, 0);
    expect(ledger.totalUnits, before);
  });

  test('insufficient bankroll rejects wager without mutation', () {
    final ledger = WagerLedger(balances: {'p': 3}, potUnits: 10);
    expect(() => ledger.place('p', 'h', 4), throwsStateError);
    expect(ledger.escrow, isEmpty);
    expect(ledger.totalUnits, 13);
  });
}
