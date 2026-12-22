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
  test('settlement approval route requires joined seat and never trusts playerId', () async {
    final invites = LanInvites();
    final seen = <String>[];
    final host = await LanHost.start(invites: invites,
        submitSettlementApproval: (seat, request) {
      seen.add(seat);
      return {'type': 'approval_received', 'revision': request['expectedRevision']};
    });
    final socket = await Socket.connect(host.address, host.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      final approval = {
        'type': 'settlement_approval', 'commandId': 'one',
        'expectedRevision': 0, 'units': 35,
      };
      expect((await send(socket, lines, approval))['message'], 'Join required');
      expect(seen, isEmpty);
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      expect((await send(socket, lines, {...approval, 'playerId': 'bob'}))['type'],
          'error');
      expect(seen, isEmpty);
      expect((await send(socket, lines, approval))['type'], 'approval_received');
      expect(seen, ['alice']);
    } finally {
      socket.destroy();
      await host.close();
    }
  });
}
