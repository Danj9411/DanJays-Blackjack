import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('LAN automatically closes a settled round and opens betting once', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.six), c(4, Rank.ten),
      c(5, Rank.ten), c(6, Rank.seven),
      c(7, Rank.nine), c(8, Rank.ten),
    ]));
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final invites = LanInvites();
    final token = invites.issue('alice');
    final host = await LanSessionHost.start(session,
        invites: invites, autoAdvanceRounds: true);
    final socket = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      Future<Map<String, dynamic>> send(Map<String, dynamic> message) async {
        final next = lines.first;
        socket.write('${jsonEncode(message)}\n');
        return Map<String, dynamic>.from(jsonDecode(await next));
      }
      expect((await send({'type': 'join', 'invite': token}))['type'], 'joined');
      final accepted = await send({
        'type': 'action', 'commandId': 'stand-1',
        'expectedRevision': 0, 'move': 'stand',
      });
      expect(accepted['type'], 'action_accepted');
      expect(session.completedRounds, 1);
      final view = await send({'type': 'get_table'});
      expect(view['phase'], 'betting');
      expect(view['revision'], 3);
      expect((await send({
        'type': 'action', 'commandId': 'stand-1',
        'expectedRevision': 0, 'move': 'stand',
      }))['type'], 'action_accepted');
      expect(session.completedRounds, 1);
      expect((await send({'type': 'get_table'}))['revision'], 3);
    } finally {
      socket.destroy();
      await host.close();
    }
  });
}
