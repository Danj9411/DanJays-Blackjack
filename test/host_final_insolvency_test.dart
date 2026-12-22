import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('final insolvency records shortfall without debiting anyone', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 28);
    final session = BlackjackSession(pool, Shoe.ordered([
      PlayingCard(1, Rank.ten, Suit.hearts),
      PlayingCard(2, Rank.seven, Suit.hearts),
      PlayingCard(3, Rank.nine, Suit.hearts),
      PlayingCard(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['p']);
    session.submitBet('p', 5);
    session.submitSideBet('p', 5);
    final round = session.markReady('p')!;
    final total = round.wagers.totalUnits;
    expect(() => HostFinalInsolvency.report(round, {'p': SettlementRecoveryStatus.active}),
        throwsStateError);
    final report = HostFinalInsolvency.report(round,
        {'p': SettlementRecoveryStatus.disconnectedGraceExpired});
    expect(report.originalShortfallUnits, 35);
    expect(report.availableContributionUnits, 8);
    expect(report.unpaidUnits, 27);
    expect(round.wagers.totalUnits, total);
    expect(round.isSettlementPending, isTrue);
  });
}
