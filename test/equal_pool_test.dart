import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/equal_pool.dart';

void main() {
  test('joining uses the existing equal pool share', () {
    final pool = PoolLedger(minimumBetUnits: 20); // $5 minimum bet.
    expect(pool.join('a', isHuman: true, balanceUnits: 400), 40);
    expect(pool.join('b', isHuman: true, balanceUnits: 400), 40);
    expect(pool.potUnits, 80);
    expect(pool.join('bot', isHuman: false, balanceUnits: 400), 40);
    expect(pool.potUnits, 120);
    expect(pool.reserveUnits, 120);
  });

  test('distribution pays equally and preserves reserve', () {
    final pool = PoolLedger(minimumBetUnits: 1);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    pool.join('c', isHuman: false, balanceUnits: 100);
    expect(pool.distribute(), 0); // At reserve, no payment.
    expect(pool.potUnits, pool.reserveUnits);
  });

  test('departure pays one share to a bot as well', () {
    final pool = PoolLedger(minimumBetUnits: 4);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    final share = pool.leave('bot');
    expect(share, 8);
    expect(pool.members.length, 1);
    expect(pool.potUnits, 8);
  });

  test('pity money goes to lowest final human, including departed', () {
    final pool = PoolLedger(minimumBetUnits: 1);
    pool.join('poor', isHuman: true, balanceUnits: 5);
    pool.join('rich', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    pool.leave('poor');
    expect(pool.close(), 'poor');
    expect(pool.potUnits, 0);
    expect(pool.isClosed, isTrue);
  });

  test('failed buy-in cannot change the pot', () {
    final pool = PoolLedger(minimumBetUnits: 10);
    expect(() => pool.join('a', isHuman: true, balanceUnits: 1), throwsStateError);
    expect(pool.potUnits, 0);
    expect(pool.members, isEmpty);
  });
}
