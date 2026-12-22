import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('expired disconnect returns equal pot share and preserves identity', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    for (final id in ['a', 'b', 'c', 'd']) {
      pool.join(id, isHuman: true, balanceUnits: 100);
    }
    expect(pool.potUnits, 40);
    final before = pool.members.first.balanceUnits;
    expect(() => pool.deactivateAfterSettlement('a', forfeitAndLeave: false), 10);
    expect(pool.potUnits, 30);
    expect(pool.inactiveHumanBalances['a'], before + 10);
    expect(pool.members.length, 3);
    expect(pool.reserveUnits, 30);
    expect(() => pool.join('a', isHuman: true, balanceUnits: 100), throwsArgumentError);
    expect(pool.rejoinInactive('a'), 10);
    expect(pool.inactiveHumanBalances.containsKey('a'), isFalse);
    expect(pool.members.length, 4);
    expect(pool.potUnits, 40);
  });

  test('Forfeit & Leave does not return a pot share', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final before = pool.members.first.balanceUnits;
    expect(pool.deactivateAfterSettlement('a', forfeitAndLeave: true), 0);
    expect(pool.inactiveHumanBalances['a'], before);
    expect(pool.potUnits, 20);
    expect(pool.members.length, 1);
  });

  test('cannot deactivate or rejoin during outstanding wagers', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    final wagers = pool.beginBetting();
    expect(() => pool.deactivateAfterSettlement('a', forfeitAndLeave: false), throwsStateError);
    expect(() => pool.rejoinInactive('a'), throwsStateError);
    pool.finishBetting(wagers);
    expect(pool.deactivateAfterSettlement('a', forfeitAndLeave: false), 10);
  });

  test('saved bankroll survives repeated rounds without inactive participation', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    pool.deactivateAfterSettlement('a', forfeitAndLeave: false);
    final saved = pool.inactiveHumanBalances['a'];
    for (var i = 0; i < 100; i++) {
      final wagers = pool.beginBetting();
      pool.finishBetting(wagers);
    }
    expect(pool.inactiveHumanBalances['a'], saved);
    expect(pool.members.map((m) => m.id), ['b']);
    pool.rejoinInactive('a');
    expect(pool.members.any((m) => m.id == 'a'), isTrue);
  });
}
