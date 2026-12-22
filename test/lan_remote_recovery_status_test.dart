import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> request) async {
  final reply = lines.first;
  socket.write('${jsonEncode(request)}\n');
  return Map<String, dynamic>.from(jsonDecode(await reply));
}

void main() {
  test('LAN recovery status requires joining and never changes money', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 28);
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
    final balance = round.wagers.balances['alice'];
    final pot = pool.potUnits;
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session, invites: invites);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {'type': 'get_recovery'}))['message'],
          'Join required');
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      expect((await send(socket, lines, {
        'type': 'get_recovery', 'playerId': 'someoneElse',
      }))['type'], 'error');
      final before = await send(socket, lines, {'type': 'get_recovery'});
      expect(before['type'], 'recovery_status');
      expect(before['pending'], isTrue);
      expect(before['requiresFundingDecision'], isTrue);
      expect(before['approved'], isFalse);
      expect(before['requestedDepositUnits'], isNull);
      final decision = await send(socket, lines, {
        'type': 'settlement_decision', 'commandId': 'add',
        'expectedRevision': before['revision'],
        'decision': 'requestAddFunds', 'units': 50,
      });
      expect(decision['type'], 'settlement_decision_accepted');
      final after = await send(socket, lines, {'type': 'get_recovery'});
      expect(after['requestedDepositUnits'], 50);
      expect(after['approved'], isFalse);
      expect(round.wagers.balances['alice'], balance);
      expect(pool.potUnits, pot);
      expect((await send(socket, lines, {'type': 'get_recovery'}))['revision'],
          after['revision']);
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
