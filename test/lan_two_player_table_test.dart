import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

TableView viewFor(String playerId) => TableView(
  phase: SessionPhase.playerTurns,
  roundNumber: 1,
  potUnits: 80,
  reserveUnits: 40,
  viewerBalanceUnits: playerId == 'alice' ? 120 : 75,
  viewerMainBetUnits: 10,
  viewerSideBetUnits: null,
  viewerReady: true,
  bettingPlayers: const ['alice', 'bob'],
  readyPlayers: const ['alice', 'bob'],
  seats: const [
    SeatView('alice', [HandView('a1', [CardFace(Rank.ace, Suit.spades)],
        finished: false, surrendered: false, doubled: false)]),
    SeatView('bob', [HandView('b1', [CardFace(Rank.king, Suit.hearts)],
        finished: false, surrendered: false, doubled: false)]),
  ],
  dealerCards: const [CardFace(Rank.five, Suit.clubs)],
  hiddenDealerCardCount: 1,
  activePlayerId: 'alice',
  availableActions: playerId == 'alice' ? {PlayerAction.hit, PlayerAction.stand} : {},
  sideBetSettlementPending: false,
  contributionPerMemberUnits: 0,
);

void main() {
  test('two joined players see their own balance, shared cards, and no hole card', () async {
    final invites = LanInvites();
    final aliceToken = invites.issue('alice');
    final bobToken = invites.issue('bob');
    final host = await LanHost.start(invites: invites, tableForPlayer: viewFor);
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
      final a = await send(alice, aliceLines, {'type': 'get_table'});
      final b = await send(bob, bobLines, {'type': 'get_table'});
      expect(a['type'], 'table');
      expect(b['type'], 'table');
      expect(a['viewerBalanceUnits'], 120);
      expect(b['viewerBalanceUnits'], 75);
      expect(a['dealerCards'], b['dealerCards']);
      expect(a['hiddenDealerCardCount'], 1);
      expect((a['dealerCards'] as List).length, 1);
      expect(a['seats'], b['seats']);
      expect(a['availableActions'], ['hit', 'stand']);
      expect(b['availableActions'], isEmpty);
      expect(jsonEncode(a), isNot(contains('viewerId')));
      expect(a.containsKey('balances'), isFalse);
      expect(b.containsKey('balances'), isFalse);
      expect(a.containsKey('shoe'), isFalse);
      expect(b.containsKey('shoe'), isFalse);
    } finally {
      alice.destroy();
      bob.destroy();
      await host.close();
    }
  });
}
