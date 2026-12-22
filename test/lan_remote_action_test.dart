import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('LAN actions enforce identity, turn, revision and replay safety', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    pool.join('bob', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.five, Suit.diamonds),
      c(3, Rank.seven, Suit.hearts), c(4, Rank.nine, Suit.spades),
      c(5, Rank.six, Suit.clubs), c(6, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('alice'), RoundSeat('bob')], {'alice': 5, 'bob': 5});
    final invites = LanInvites();
    final aToken = invites.issue('alice');
    final bToken = invites.issue('bob');
    final host = await LanSessionHost.start(session, invites: invites);
    final a = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    final b = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final aLines = a.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      final bLines = b.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
          Map<String, dynamic> message) async {
        final next = lines.first;
        socket.write('${jsonEncode(message)}\n');
        return Map<String, dynamic>.from(jsonDecode(await next));
      }
      Map<String, dynamic> move(String id, int rev, String action) => {
        'type': 'action', 'commandId': id, 'expectedRevision': rev, 'move': action,
      };
      expect((await send(a, aLines, move('nojoin', 0, 'stand')))['message'], 'Join required');
      await send(a, aLines, {'type': 'join', 'invite': aToken});
      await send(b, bLines, {'type': 'join', 'invite': bToken});
      expect((await send(b, bLines, move('wrongturn', 0, 'stand')))['message'], 'Action rejected');
      final before = await send(a, aLines, {'type': 'get_table'});
      expect(before['revision'], 0);
      final accepted = await send(a, aLines, move('one', 0, 'stand'));
      expect(accepted['type'], 'action_accepted');
      expect(accepted['revision'], 1);
      expect((await send(a, aLines, move('one', 0, 'stand')))['revision'], 1);
      expect((await send(a, aLines, move('one', 0, 'hit')))['message'], 'Action rejected');
      expect((await send(a, aLines, move('two', 0, 'stand')))['message'], 'Action rejected');
      final bobView = await send(b, bLines, {'type': 'get_table'});
      expect(bobView['revision'], 1);
      expect(bobView['activePlayerId'], 'bob');
      expect(bobView['availableActions'], isNotEmpty);
    } finally {
      a.destroy();
      b.destroy();
      await host.close();
    }
  });
}
