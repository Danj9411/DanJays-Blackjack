import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> request) async {
  final response = lines.first;
  socket.write('${jsonEncode(request)}\n');
  return Map<String, dynamic>.from(jsonDecode(await response));
}

void main() {
  test('LAN human and bot complete two rounds despite invalid requests', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final cards = <PlayingCard>[];
    for (var i = 0; i < 2; i++) {
      final n = i * 6;
      cards.addAll([
        PlayingCard(n + 1, Rank.ten, Suit.clubs),
        PlayingCard(n + 2, Rank.ten, Suit.hearts),
        PlayingCard(n + 3, Rank.ten, Suit.spades),
        PlayingCard(n + 4, Rank.seven, Suit.diamonds),
        PlayingCard(n + 5, Rank.seven, Suit.clubs),
        PlayingCard(n + 6, Rank.queen, Suit.hearts),
      ]);
    }
    final session = BlackjackSession(pool, Shoe.ordered(cards),
        config: const RulesConfig(reshuffleThresholdPerSeat: 0));
    final commands = HostSessionCommands(session);
    session.openBetting(['alice', 'bot']);
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, commands: commands,
        aiPlayers: [AiPlayerController(session, 'bot')]);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {'type': 'get_table'}))['message'],
          'Join required');
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      for (var round = 1; round <= 2; round++) {
        expect(session.readyPlayers, contains('bot'));
        final revision = (await send(socket, lines,
            {'type': 'get_table'}))['revision'] as int;
        expect((await send(socket, lines, {
          'type': 'session_command', 'commandId': 'bad-$round',
          'expectedRevision': revision, 'kind': 'submitBet', 'units': 'five',
        }))['type'], 'error');
        expect((await send(socket, lines,
            {'type': 'get_table'}))['revision'], revision);
        final bet = await send(socket, lines, {
          'type': 'session_command', 'commandId': 'bet-$round',
          'expectedRevision': revision, 'kind': 'submitBet', 'units': 5,
        });
        expect(bet['type'], 'command_accepted');
        expect((await send(socket, lines, {
          'type': 'session_command', 'commandId': 'bet-$round',
          'expectedRevision': revision, 'kind': 'submitBet', 'units': 5,
        }))['type'], 'command_accepted');
        final ready = await send(socket, lines, {
          'type': 'session_command', 'commandId': 'ready-$round',
          'expectedRevision': bet['revision'], 'kind': 'ready',
        });
        expect(ready['type'], 'command_accepted');
        expect(session.phase, SessionPhase.playerTurns);
        final stand = await send(socket, lines, {
          'type': 'action', 'commandId': 'stand-$round',
          'expectedRevision': ready['revision'], 'move': 'stand',
        });
        expect(stand['type'], 'action_accepted');
        managed.ticker.tick();
        expect(session.completedRounds, round);
        expect(session.currentRound, isNull);
        final settledRevision = commands.revision;
        managed.ticker.tick();
        expect(commands.revision, settledRevision);
        expect(session.completedRounds, round);
        expect(pool.needsReplenishment, isFalse);
      }
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
