import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('managed host makes bot bet and ready once using shared revisions', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      PlayingCard(1, Rank.ten, Suit.clubs),
      PlayingCard(2, Rank.nine, Suit.hearts),
      PlayingCard(3, Rank.seven, Suit.spades),
      PlayingCard(4, Rank.ten, Suit.diamonds),
      PlayingCard(5, Rank.eight, Suit.clubs),
      PlayingCard(6, Rank.six, Suit.hearts),
    ]));
    session.openBetting(['alice', 'bot']);
    final commands = HostSessionCommands(session);
    final host = await LanManagedSessionHost.start(session,
        commands: commands,
        aiPlayers: [AiPlayerController(session, 'bot')]);
    addTearDown(host.close);
    expect(session.submittedBets['bot'], 5);
    expect(session.readyPlayers, contains('bot'));
    final revision = commands.revision;
    expect(revision, greaterThan(0));
    host.ticker.tick();
    expect(commands.revision, revision);
    expect(session.submittedBets['bot'], 5);
    expect(session.currentRound, isNull);
  });
}
