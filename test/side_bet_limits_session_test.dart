import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('core accepts side minimum lower than main and enforces side maximum', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 100);
    pool.join('ai', isHuman: false, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4),
        sideMinimumBetUnits: 1, sideMaximumBetUnits: 4);
    session.openBetting(['human']);
    session.submitBet('human', 5);
    expect(() => session.submitSideBet('human', 5), throwsArgumentError);
    session.submitSideBet('human', 1);
    expect(session.submittedSideBets['human'], 1);
    session.markReady('human');
    expect(session.currentRound!.sideStakes['human'], 1);
  });

  test('core refuses a side bet below its separate minimum', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4),
        sideMinimumBetUnits: 3, sideMaximumBetUnits: 8);
    session.openBetting(['human']);
    session.submitBet('human', 5);
    expect(() => session.submitSideBet('human', 2), throwsArgumentError);
    session.submitSideBet('human', 3);
    expect(session.submittedSideBets['human'], 3);
  });
}
