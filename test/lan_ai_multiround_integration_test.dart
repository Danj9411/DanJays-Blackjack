import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('human and AI play consecutive managed LAN rounds without duplicate close', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final cards = <PlayingCard>[];
    for (var round = 0; round < 2; round++) {
      final n = round * 6;
      cards.addAll([
        card(n + 1, Rank.ten, Suit.clubs),
        card(n + 2, Rank.ten, Suit.hearts),
        card(n + 3, Rank.ten, Suit.spades),
        card(n + 4, Rank.seven, Suit.diamonds),
        card(n + 5, Rank.seven, Suit.clubs),
        card(n + 6, Rank.queen, Suit.hearts),
      ]);
    }
    final session = BlackjackSession(pool, Shoe.ordered(cards),
        config: const RulesConfig(reshuffleThresholdPerSeat: 0));
    final commands = HostSessionCommands(session);
    session.openBetting(['alice', 'bot']);
    final managed = await LanManagedSessionHost.start(session,
        commands: commands, aiPlayers: [AiPlayerController(session, 'bot')]);
    addTearDown(managed.close);
    var serial = 0;
    void human(SessionCommandKind kind, {int? units, PlayerAction? action}) {
      commands.submit(HostSeatBinding('alice'), SessionCommandRequest(
        commandId: 'human-${++serial}', expectedRevision: commands.revision,
        kind: kind, units: units, action: action,
      ));
    }

    for (var round = 1; round <= 2; round++) {
      expect(session.isBettingOpen, isTrue);
      expect(session.readyPlayers, contains('bot'));
      human(SessionCommandKind.submitBet, units: 5);
      human(SessionCommandKind.ready);
      expect(session.phase, SessionPhase.playerTurns);
      human(SessionCommandKind.action, action: PlayerAction.stand);
      managed.ticker.tick();
      expect(session.completedRounds, round);
      expect(session.currentRound, isNull);
      expect(session.isBettingOpen, isTrue);
      expect(session.readyPlayers, contains('bot'));
      final revision = commands.revision;
      managed.ticker.tick();
      expect(commands.revision, revision);
      expect(session.completedRounds, round);
    }
    expect(pool.needsReplenishment, isFalse);
  });
}
