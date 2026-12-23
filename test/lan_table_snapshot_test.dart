import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/lan_table_snapshot.dart';
import 'package:test/test.dart';

void main() {
  test('network snapshots omit the local table-cash diagnostic', () {
    const view = TableView(
      phase: SessionPhase.betting, roundNumber: 1, potUnits: 50,
      reserveUnits: 20, viewerBalanceUnits: 100,
      viewerMainBetUnits: null, viewerSideBetUnits: null,
      viewerReady: false, bettingPlayers: [], readyPlayers: [],
      seats: [], dealerCards: [], hiddenDealerCardCount: 0,
      activePlayerId: null, availableActions: {},
      sideBetSettlementPending: false, contributionPerMemberUnits: 0,
    );
    final snapshot = LanTableSnapshot.encode(view);
    expect(snapshot.containsKey('tableCashUnits'), isFalse);
    expect(snapshot.containsKey('tableCash'), isFalse);
  });

  test('table requires joining and uses the socket-bound player identity', () async {
    final invites = LanInvites();
    final aliceToken = invites.issue('alice');
    final bobToken = invites.issue('bob');
    final requested = <String>[];
    final host = await LanHost.start(invites: invites, tableForPlayer: (id) {
      requested.add(id);
      throw ArgumentError('No active table');
    });
    try {
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final replies = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      try {
        Future<Map<String, dynamic>> send(Map<String, dynamic> message) async {
          final next = replies.first;
          socket.write('${jsonEncode(message)}\n');
          return Map<String, dynamic>.from(jsonDecode(await next));
        }
        expect((await send({'type': 'get_table'}))['message'], 'Join required');
        expect(requested, isEmpty);
        expect((await send({'type': 'join', 'invite': aliceToken}))['playerId'], 'alice');
        expect((await send({'type': 'get_table'}))['message'], 'Table unavailable');
        expect(requested, ['alice']);
        expect((await send({'type': 'get_table', 'playerId': 'bob'}))['message'],
            'Unsupported request');
        expect(requested, ['alice']);
        expect(bobToken, isNotEmpty);
      } finally {
        socket.destroy();
      }
    } finally {
      await host.close();
    }
  });
}
