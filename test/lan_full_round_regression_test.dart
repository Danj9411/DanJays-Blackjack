import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> message) async {
  final next = lines.first;
  socket.write('${jsonEncode(message)}\n');
  return Map<String, dynamic>.from(jsonDecode(await next));
}

Map<String, dynamic> cmd(String id, int rev, String kind, {int? units}) => {
  'type': 'session_command', 'commandId': id,
  'expectedRevision': rev, 'kind': kind,
  if (units != null) 'units': units,
};

void main() {
  test('two LAN clients complete a funded round and start the next', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.nine, Suit.hearts),
      c(3, Rank.seven, Suit.spades), c(4, Rank.eight, Suit.diamonds),
      c(5, Rank.six, Suit.hearts), c(6, Rank.ten, Suit.clubs),
      c(7, Rank.ten, Suit.hearts), c(8, Rank.nine, Suit.spades),
      c(9, Rank.seven, Suit.clubs), c(10, Rank.eight, Suit.hearts),
      c(11, Rank.six, Suit.spades), c(12, Rank.ten, Suit.diamonds),
    ]));
    session.openBetting(['alice', 'bob']);
    final invites = LanInvites();
    final aliceToken = invites.issue('alice');
    final bobToken = invites.issue('bob');
    final host = await LanSessionHost.start(session, invites: invites);
    final a = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    final b = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final al = a.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      final bl = b.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      await send(a, al, {'type': 'join', 'invite': aliceToken});
      await send(b, bl, {'type': 'join', 'invite': bobToken});
      var revision = 0;
      Future<void> wagerAndReady(String prefix) async {
        var response = await send(a, al, cmd('$prefix-a-bet', revision, 'submitBet', units: 5));
        revision = response['revision'] as int;
        response = await send(b, bl, cmd('$prefix-b-bet', revision, 'submitBet', units: 5));
        revision = response['revision'] as int;
        response = await send(a, al, cmd('$prefix-a-ready', revision, 'ready'));
        revision = response['revision'] as int;
        response = await send(b, bl, cmd('$prefix-b-ready', revision, 'ready'));
        revision = response['revision'] as int;
        expect(session.isBettingOpen, isFalse);
      }
      Future<void> finishHands(String prefix) async {
        var response = await send(a, al, {
          'type': 'action', 'commandId': '$prefix-a-stand',
          'expectedRevision': revision, 'move': 'stand',
        });
        expect(response['type'], 'action_accepted');
        revision = response['revision'] as int;
        response = await send(b, bl, {
          'type': 'action', 'commandId': '$prefix-b-stand',
          'expectedRevision': revision, 'move': 'stand',
        });
        expect(response['type'], 'action_accepted');
        revision = response['revision'] as int;
        expect(session.currentRound!.isSettled, isTrue);
      }
      await wagerAndReady('first');
      await finishHands('first');
      final afterFirst = pool.members.map((m) => m.balanceUnits).toList();
      session.completeRound();
      expect(session.completedRounds, 1);
      if (pool.needsReplenishment) {
        pool.replenish();
      }
      session.openBetting(['alice', 'bob']);
      expect((await send(a, al, {'type': 'get_table'}))['phase'], 'betting');
      await wagerAndReady('second');
      await finishHands('second');
      expect(session.completedRounds, 1);
      expect(pool.members.length, 2);
      expect(afterFirst.length, 2);
      expect((await send(b, bl, {'type': 'get_table'}))['phase'], 'roundSettled');
    } finally {
      a.destroy();
      b.destroy();
      await host.close();
    }
  });

  test('dropped socket does not allow replay of a consumed invitation', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final invites = LanInvites();
    final token = invites.issue('alice');
    final host = await LanSessionHost.start(session, invites: invites);
    try {
      final first = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final firstLines = first.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(first, firstLines, {'type': 'join', 'invite': token}))['type'], 'joined');
      final balance = pool.members.single.balanceUnits;
      first.destroy();
      final second = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final secondLines = second.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).asBroadcastStream();
        expect((await send(second, secondLines, {'type': 'join', 'invite': token}))['message'],
            'Invalid invitation');
        expect(pool.members.single.balanceUnits, balance);
      } finally {
        second.destroy();
      }
    } finally {
      await host.close();
    }
  });
}
