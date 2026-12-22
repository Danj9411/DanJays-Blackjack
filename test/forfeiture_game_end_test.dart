import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('forfeited player never receives the game-end residual', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('forfeit', isHuman: true, balanceUnits: 100);
    pool.join('stay', isHuman: true, balanceUnits: 100);
    final totalBefore = pool.potUnits +
        pool.members.fold<int>(0, (sum, m) => sum + m.balanceUnits);
    pool.deactivateAfterSettlement('forfeit', forfeitAndLeave: true);
    expect(pool.forfeitedHumanIds, {'forfeit'});
    expect(pool.inactiveHumanBalances['forfeit'], 0);
    expect(pool.close(), 'stay');
    expect(pool.inactiveHumanBalances['forfeit'], 0);
    expect(pool.potUnits, 0);
    expect(pool.members.single.balanceUnits, totalBefore);
  });

  test('no eligible human means forfeited pot stays untouched', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('forfeit', isHuman: true, balanceUnits: 100);
    pool.deactivateAfterSettlement('forfeit', forfeitAndLeave: true);
    final pot = pool.potUnits;
    expect(() => pool.close(), throwsStateError);
    expect(pool.isClosed, isFalse);
    expect(pool.potUnits, pot);
    expect(pool.inactiveHumanBalances['forfeit'], 0);
  });

  test('normal disconnected departure remains eligible for residual', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('returning', isHuman: true, balanceUnits: 100);
    pool.deactivateAfterSettlement('returning', forfeitAndLeave: false);
    expect(pool.close(), 'returning');
    expect(pool.potUnits, 0);
  });
}
