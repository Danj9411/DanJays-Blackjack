import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> request) async {
  final next = lines.first;
  socket.write('${jsonEncode(request)}\n');
  return Map<String, dynamic>.from(jsonDecode(await next));
}

void main() {
  test('managed LAN pays only after approval and never settles twice', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.hearts),
      const PlayingCard(2, Rank.seven, Suit.hearts),
      const PlayingCard(3, Rank.nine, Suit.hearts),
      const PlayingCard(4, Rank.ten, Suit.clubs),
    ]));
    session.openBetting(['alice']);
    session.submitBet('alice', 5);
    session.submitSideBet('alice', 5);
    final funded = session.markReady('alice')!;
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, autoSettleApproved: true);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      final before = funded.wagers.balances['alice'];
      managed.ticker.tick();
      expect(funded.isSettlementPending, isTrue);
      expect(funded.wagers.balances['alice'], before);
      final revision = (await send(socket, lines, {'type': 'get_table'}))['revision'] as int;
      expect((await send(socket, lines, {
        'type': 'settlement_approval', 'commandId': 'approve',
        'expectedRevision': revision, 'units': 35,
      }))['type'], 'settlement_approval_accepted');
      expect(funded.wagers.balances['alice'], before);
      managed.ticker.tick();
      expect(funded.areSideBetsSettled, isTrue);
      final after = funded.wagers.balances['alice'];
      expect(after, before! - 35 + 50);
      managed.ticker.tick();
      expect(funded.wagers.balances['alice'], after);
      expect(funded.areSideBetsSettled, isTrue);
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
