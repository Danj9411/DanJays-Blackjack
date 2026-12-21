import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

void main() {
  test('settled win flows into equal pool and conserves quarter units', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    final initialTotal = pool.potUnits +
        pool.members.fold<int>(0, (s, m) => s + m.balanceUnits);
    final wagers = pool.beginBetting();
    wagers.place('alice', 'alice:0', 5);
    wagers.settle('alice', 'alice:0', WagerOutcome.win);
    pool.finishBetting(wagers);
    expect(pool.members.first.balanceUnits, 95);
    expect(pool.potUnits, 15);
    expect(pool.potUnits +
        pool.members.fold<int>(0, (s, m) => s + m.balanceUnits), initialTotal);
    expect(pool.isBetting, isFalse);
  });

  test('membership and distribution locked while wagers are active', () {
    final pool = PoolLedger(minimumBetUnits: 2);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final wagers = pool.beginBetting();
    expect(() => pool.leave('a'), throwsStateError);
    expect(() => pool.distribute(), throwsStateError);
    expect(() => pool.close(), throwsStateError);
    expect(() => pool.join('b', isHuman: false, balanceUnits: 100), throwsStateError);
    expect(() => pool.beginBetting(), throwsStateError);
    pool.finishBetting(wagers);
    expect(pool.isBetting, isFalse);
  });

  test('cannot finish window with an unsettled wager', () {
    final pool = PoolLedger(minimumBetUnits: 2);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final wagers = pool.beginBetting();
    wagers.place('a', 'a:0', 2);
    expect(() => pool.finishBetting(wagers), throwsStateError);
    expect(pool.isBetting, isTrue);
    wagers.settle('a', 'a:0', WagerOutcome.push);
    pool.finishBetting(wagers);
    expect(pool.members.single.balanceUnits, 96);
    expect(pool.potUnits, 4);
  });

  test('cannot settle another players hand', () {
    final ledger = WagerLedger(balances: {'a': 20, 'b': 20}, potUnits: 20);
    ledger.place('a', 'a:0', 4);
    expect(() => ledger.settle('b', 'a:0', WagerOutcome.win), throwsArgumentError);
    expect(ledger.escrow['a:0'], 4);
    expect(ledger.totalUnits, 60);
  });
}
