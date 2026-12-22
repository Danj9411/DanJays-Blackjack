import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/lan_session_host.dart';
import 'package:test/test.dart';

PlayingCard card(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('joined players receive fresh, private views from a live session', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    pool.join('bob', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      card(1, Rank.ten, Suit.clubs), card(2, Rank.five, Suit.diamonds),
      card(3, Rank.seven, Suit.hearts), card(4, Rank.nine, Suit.spades),
      card(5, Rank.six, Suit.clubs), card(6, Rank.ten, Suit.diamonds),
    ]));
    session.openBetting(['alice', 'bob']);
    final invites = LanInvites();
    final aliceToken = invites.issue('alice');
    final bobToken = invites.issue('bob');
    final host = await LanSessionHost.start(session, invites: invites);
    final alice = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    final bob = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final aliceLines = alice.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      final bobLines = bob.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
          Map<String, dynamic> request) async {
        final response = lines.first;
        socket.write('${jsonEncode(request)}\n');
        return Map<String, dynamic>.from(jsonDecode(await response));
      }
      expect((await send(alice, aliceLines, {'type': 'join', 'invite': aliceToken}))['type'], 'joined');
      expect((await send(bob, bobLines, {'type': 'join', 'invite': bobToken}))['type'], 'joined');
      final before = await send(alice, aliceLines, {'type': 'get_table'});
      expect(before['phase'], 'betting');
      expect(before['seats'], isEmpty);
      expect(before['viewerBalanceUnits'], TableProjection.forPlayer(session, 'alice').viewerBalanceUnits);
      session.cancelBetting();
      session.startRound([RoundSeat('alice'), RoundSeat('bob')], {'alice': 5, 'bob': 5});
      final a = await send(alice, aliceLines, {'type': 'get_table'});
      final b = await send(bob, bobLines, {'type': 'get_table'});
      expect(a['phase'], 'playerTurns');
      expect(a['seats'], b['seats']);
      expect(a['dealerCards'], b['dealerCards']);
      expect((a['dealerCards'] as List).length, 1);
      expect(a['hiddenDealerCardCount'], 1);
      expect(a['viewerBalanceUnits'], TableProjection.forPlayer(session, 'alice').viewerBalanceUnits);
      expect(b['viewerBalanceUnits'], TableProjection.forPlayer(session, 'bob').viewerBalanceUnits);
      expect(a['availableActions'], isNotEmpty);
      expect(b['availableActions'], isEmpty);
      expect(a.containsKey('balances'), isFalse);
      expect(b.containsKey('balances'), isFalse);
      session.act('alice', PlayerAction.stand);
      final updated = await send(bob, bobLines, {'type': 'get_table'});
      expect(updated['activePlayerId'], 'bob');
      expect(updated['availableActions'], isNotEmpty);
    } finally {
      alice.destroy();
      bob.destroy();
      await host.close();
    }
  });
}
