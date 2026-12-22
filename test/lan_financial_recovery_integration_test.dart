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
  test('LAN host shows pending settlement and never charges without approval', () async {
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
    final round = session.markReady('alice')!;
    expect(round.isSettlementPending, isTrue);
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session, invites: invites);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      expect((await send(socket, lines, {'type': 'get_table'}))['phase'],
          'settlementPending');
      managed.ticker.tick();
      final loop = managed.ticker.recovery.currentLoop!;
      final recovery = loop.recovery!;
      expect(recovery.plan.contributions, {'alice': 35});
      final balance = round.wagers.balances['alice'];
      final pot = pool.potUnits;
      for (var i = 0; i < 3; i++) {
        managed.ticker.tick();
      }
      expect(round.wagers.balances['alice'], balance);
      expect(pool.potUnits, pot);
      expect(loop.settleIfApproved(), isFalse);
      expect(() => recovery.approveContribution('alice', 34), throwsStateError);
      expect(round.wagers.balances['alice'], balance);
      recovery.approveContribution('alice', 35);
      expect(loop.settleIfApproved(), isTrue);
      expect(round.areSideBetsSettled, isTrue);
      expect(loop.settleIfApproved(), isFalse);
      expect(round.wagers.balances['alice'], balance! - 35 + 50);
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
