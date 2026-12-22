import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PoolLedger fundedPool({int a = 100, int b = 100, int c = 100}) {
  final pool = PoolLedger(minimumBetUnits: 20);
  pool.join('a', isHuman: true, balanceUnits: a);
  pool.join('b', isHuman: true, balanceUnits: b);
  pool.join('c', isHuman: false, balanceUnits: c);
  return pool;
}

void reducePot(PoolLedger pool, int units) {
  final ledger = pool.beginBetting();
  ledger.place('a', 'a-h1', units);
  ledger.settle('a', 'a-h1', WagerOutcome.win);
  pool.finishBetting(ledger);
}

void main() {
  test('equal payments round up in quarter-dollar units', () {
    final pool = fundedPool();
    expect(pool.reserveUnits, 120);
    reducePot(pool, 5);
    expect(pool.potUnits, 115);
    expect(pool.needsReplenishment, isTrue);
    expect(pool.replenishmentPerMemberUnits, 2);
    final before = {for (final m in pool.members) m.id: m.balanceUnits};
    expect(pool.replenish(), 2);
    expect(pool.potUnits, 121);
    for (final member in pool.members) {
      expect(member.balanceUnits, before[member.id]! - 2);
    }
    expect(pool.needsReplenishment, isFalse);
    expect(pool.replenish(), 0);
  });

  test('betting is blocked below reserve without changing money', () {
    final pool = fundedPool();
    reducePot(pool, 5);
    final before = pool.potUnits;
    expect(() => pool.beginBetting(), throwsStateError);
    expect(pool.potUnits, before);
    expect(pool.isBetting, isFalse);
    pool.replenish();
    expect(() => pool.beginBetting(), returnsNormally);
  });

  test('insufficient bankroll rejects all contributions atomically', () {
    final pool = fundedPool(b: 40);
    reducePot(pool, 5);
    final before = {for (final m in pool.members) m.id: m.balanceUnits};
    final potBefore = pool.potUnits;
    expect(pool.replenishmentPerMemberUnits, 2);
    expect(() => pool.replenish(), throwsStateError);
    expect(pool.potUnits, potBefore);
    for (final member in pool.members) {
      expect(member.balanceUnits, before[member.id]);
    }
    expect(pool.isBetting, isFalse);
  });

  test('adding funds enables a blocked member to replenish', () {
    final pool = fundedPool(b: 40);
    reducePot(pool, 5);
    expect(() => pool.replenish(), throwsStateError);
    pool.addFunds('b', 2);
    expect(pool.replenish(), 2);
    expect(pool.potUnits, 121);
    expect(pool.members.firstWhere((m) => m.id == 'b').balanceUnits, 0);
  });

  test('color up pays pot share and recalculates remaining reserve', () {
    final pool = fundedPool(b: 40);
    reducePot(pool, 5);
    final share = pool.leave('b');
    expect(share, 38);
    expect(pool.members.map((m) => m.id), isNot(contains('b')));
    expect(pool.potUnits, 77);
    expect(pool.reserveUnits, 80);
    expect(pool.replenishmentPerMemberUnits, 2);
    expect(pool.replenish(), 2);
    expect(pool.potUnits, 81);
  });

  test('replenishment and add funds are forbidden during betting', () {
    final pool = fundedPool();
    pool.beginBetting();
    expect(() => pool.replenish(), throwsStateError);
    expect(() => pool.addFunds('a', 4), throwsStateError);
    expect(() => pool.leave('a'), throwsStateError);
  });

  test('empty pool cannot replenish and invalid top-ups are rejected', () {
    final pool = PoolLedger(minimumBetUnits: 20);
    expect(() => pool.replenish(), throwsStateError);
    expect(() => pool.addFunds('missing', 4), throwsArgumentError);
    pool.join('a', isHuman: true, balanceUnits: 100);
    expect(() => pool.addFunds('a', 0), throwsArgumentError);
    expect(() => pool.addFunds('missing', 4), throwsArgumentError);
  });
}
