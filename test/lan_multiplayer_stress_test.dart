import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

class TestClient {
  final Socket socket;
  final Stream<String> lines;
  TestClient._(this.socket, this.lines);

  static Future<TestClient> connect(int port) async {
    final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
    return TestClient._(socket, socket.cast<List<int>>()
        .transform(utf8.decoder).transform(const LineSplitter())
        .asBroadcastStream());
  }

  Future<Map<String, dynamic>> send(Map<String, dynamic> message) async {
    final reply = lines.first;
    socket.write('${jsonEncode(message)}\n');
    return Map<String, dynamic>.from(jsonDecode(await reply));
  }

  void close() => socket.destroy();
}

Map<String, dynamic> command(String id, int revision, String kind,
    {int? units}) => {
  'type': 'session_command',
  'commandId': id,
  'expectedRevision': revision,
  'kind': kind,
  if (units != null) 'units': units,
};

void main() {
  test('managed LAN runs three rounds with unique commands and no double close', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 300);
    final cards = <PlayingCard>[];
    for (var i = 0; i < 3; i++) {
      final n = i * 4;
      // Player gets 10 + 7; dealer gets 9 + 10. Dealer wins each round,
      // so the shared pot stays above reserve without a replenishment step.
      cards.addAll([
        c(n + 1, Rank.ten, Suit.clubs),
        c(n + 2, Rank.nine, Suit.hearts),
        c(n + 3, Rank.seven, Suit.spades),
        c(n + 4, Rank.ten, Suit.diamonds),
      ]);
    }
    final session = BlackjackSession(pool, Shoe.ordered(cards),
        config: const RulesConfig(reshuffleThresholdPerSeat: 0));
    session.openBetting(['alice']);
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session, invites: invites);
    final client = await TestClient.connect(managed.port);
    try {
      expect((await client.send({
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      for (var round = 1; round <= 3; round++) {
        var revision = (await client.send({'type': 'get_table'}))['revision'] as int;
        var response = await client.send(command('bet-$round', revision,
            'submitBet', units: 5));
        expect(response['type'], 'command_accepted');
        revision = response['revision'] as int;
        response = await client.send(command('ready-$round', revision, 'ready'));
        expect(response['type'], 'command_accepted');
        revision = response['revision'] as int;
        response = await client.send({
          'type': 'action', 'commandId': 'stand-$round',
          'expectedRevision': revision, 'move': 'stand',
        });
        expect(response['type'], 'action_accepted');
        expect(session.phase, SessionPhase.roundSettled);
        expect(pool.needsReplenishment, isFalse);
        managed.ticker.tick();
        expect(session.completedRounds, round);
        managed.ticker.tick();
        expect(session.completedRounds, round);
        if (round < 3) {
          expect(session.isBettingOpen, isTrue);
        }
      }
      expect(pool.members.length, 1);
      expect(session.completedRounds, 3);
    } finally {
      client.close();
      await managed.close();
    }
  });

  test('two sockets reject stale, replayed and cross-seat commands', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice', 'bob']);
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session, invites: invites);
    final alice = await TestClient.connect(managed.port);
    final bob = await TestClient.connect(managed.port);
    try {
      expect((await alice.send({'type': 'join',
        'invite': invites.issue('alice')}))['type'], 'joined');
      expect((await bob.send({'type': 'join',
        'invite': invites.issue('bob')}))['type'], 'joined');
      final first = await alice.send(command('a-bet', 0, 'submitBet', units: 5));
      expect(first['type'], 'command_accepted');
      final revision = first['revision'] as int;
      expect((await bob.send(command('stale', 0, 'submitBet', units: 5)))['type'],
          'error');
      expect((await alice.send(command('a-bet', 0, 'submitBet', units: 5)))['revision'],
          revision);
      expect((await alice.send(command('a-bet', 0, 'submitBet', units: 10)))['type'],
          'error');
      expect(session.submittedBets, {'alice': 5});
      expect((await bob.send(command('b-bet', revision, 'submitBet', units: 5)))
          ['type'], 'command_accepted');
      expect(session.submittedBets, {'alice': 5, 'bob': 5});
      expect((await bob.send({'type': 'get_table'}))['revision'],
          greaterThan(revision));
    } finally {
      alice.close();
      bob.close();
      await managed.close();
    }
  });
}
