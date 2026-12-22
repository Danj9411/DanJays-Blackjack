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
  test('connected player approves exact settlement once without automatic debit', () async {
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
    final managed = await LanManagedSessionHost.start(session, invites: invites);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      final balance = funded.wagers.balances['alice'];
      final pot = pool.potUnits;
      final revision = (await send(socket, lines, {'type': 'get_table'}))['revision'] as int;
      Map<String, dynamic> approval(String id, int units) => {
        'type': 'settlement_approval', 'commandId': id,
        'expectedRevision': revision, 'units': units,
      };
      expect((await send(socket, lines, approval('bad', 34)))['type'], 'error');
      expect((await send(socket, lines, approval('ok', 35)))['type'],
          'settlement_approval_accepted');
      expect((await send(socket, lines, approval('ok', 35)))['type'],
          'settlement_approval_accepted');
      expect((await send(socket, lines, approval('ok', 34)))['type'], 'error');
      expect(funded.wagers.balances['alice'], balance);
      expect(pool.potUnits, pot);
      expect(managed.ticker.recovery.currentLoop!.settleIfApproved(), isTrue);
      expect(funded.areSideBetsSettled, isTrue);
      expect(managed.ticker.recovery.currentLoop!.settleIfApproved(), isFalse);
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
