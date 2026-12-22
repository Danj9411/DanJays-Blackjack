import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';
import '../example/round_results_builder.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('settled round reports human and AI bankrolls and pot without changing funds', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final starting = {for (final m in pool.members) m.id: m.balanceUnits};
    final startingPot = pool.potUnits;
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.ten),
      c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.seven),
    ]);
    final session = BlackjackSession(pool, shoe);
    final bot = AiPlayerController(session, 'bot',
        bettingProfile: const AiBettingProfile(mainBetMultiplier: 2));
    session.openBetting(['human', 'bot']);
    session.submitBet('human', 5);
    bot.betAndReady();
    session.markReady('human');
    session.act('human', PlayerAction.stand);
    expect(bot.actIfTurn(), isTrue);
    expect(session.phase, SessionPhase.roundSettled);
    final before = session.currentRound!.wagers.totalUnits;
    final reports = buildRoundResults(session, {'human': 'You', 'bot': 'Ace'},
        starting, {'human': 0, 'bot': 0});
    expect(reports, hasLength(2));
    expect(reports.map((r) => r.playerName), containsAll(['You', 'Ace']));
    for (final report in reports) {
      expect(report.unexplainedUnits, 0);
      expect(report.lines, isNotEmpty);
    }
    final output = formatRoundResults(session, {'human': 'You', 'bot': 'Ace'},
        starting, const {});
    expect(output, contains('DEALER:'));
    expect(output, contains('SHARED POT SUMMARY'));
    expect(output, contains('Starting pot: \$${(startingPot / 4).toStringAsFixed(2)}'));
    expect(output, contains('Ending pot: \$${(session.currentRound!.wagers.potUnits / 4).toStringAsFixed(2)}'));
    expect(output, contains('Required reserve:'));
    expect(session.currentRound!.wagers.totalUnits, before);
  });

  test('busted hand shows LOSS (BUST) without altering payout', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('human', isHuman: true, balanceUnits: 200);
    final starting = {for (final m in pool.members) m.id: m.balanceUnits};
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine),
      c(3, Rank.eight), c(4, Rank.seven),
      c(5, Rank.ten),
    ]);
    final session = BlackjackSession(pool, shoe);
    session.startRound([RoundSeat('human')], {'human': 5});
    expect(session.phase, SessionPhase.playerTurns);
    session.act('human', PlayerAction.hit);
    expect(session.phase, SessionPhase.roundSettled);
    final report = buildRoundResults(session, {'human': 'You'}, starting, const {}).single;
    expect(report.lines.single.outcome, 'LOSS (BUST)');
    expect(report.lines.single.payoutUnits, 0);
    expect(report.unexplainedUnits, 0);
  });
}
