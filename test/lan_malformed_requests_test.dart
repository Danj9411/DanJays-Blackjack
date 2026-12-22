import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('bad JSON and wrong payload types do not stop a LAN connection', () async {
    final host = await LanHost.start();
    final socket = await Socket.connect(host.address, host.port);
    addTearDown(() async {
      socket.destroy();
      await host.close();
    });
    final responses = socket.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).asBroadcastStream();

    Future<Map<String, dynamic>> sendRaw(String message) async {
      final response = responses.first;
      socket.write('$message\n');
      return Map<String, dynamic>.from(jsonDecode(await response));
    }

    expect((await sendRaw('{not json'))['type'], 'error');
    expect((await sendRaw('[]'))['type'], 'error');
    expect((await sendRaw('null'))['type'], 'error');
    expect((await sendRaw('{"type":"join","invite":123}'))['type'], 'error');
    expect((await sendRaw('{"type":"action","commandId":4,"expectedRevision":0,"move":"hit"}'))['type'], 'error');
    expect((await sendRaw('{"type":"settlement_decision","commandId":"x","expectedRevision":"wrong","decision":"requestAddFunds","units":5}'))['type'], 'error');
    expect((await sendRaw('{"type":"get_recovery","playerId":"alice"}'))['type'], 'error');
    expect((await sendRaw('{"type":"ping"}'))['type'], 'pong');
  });

  test('unexpected handler exception returns safe error and host stays usable', () async {
    final invites = LanInvites();
    final host = await LanHost.start(
      invites: invites,
      // Exception is neither ArgumentError nor StateError, so this tests the
      // unexpected-failure fallback rather than normal request validation.
      submitAction: (_, __) => throw Exception('internal detail'),
    );
    final socket = await Socket.connect(host.address, host.port);
    addTearDown(() async {
      socket.destroy();
      await host.close();
    });
    final responses = socket.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).asBroadcastStream();
    Future<Map<String, dynamic>> send(Map<String, dynamic> message) async {
      final response = responses.first;
      socket.write('${jsonEncode(message)}\n');
      return Map<String, dynamic>.from(jsonDecode(await response));
    }
    expect((await send({'type': 'join', 'invite': invites.issue('alice')}))['type'], 'joined');
    final failed = await send({
      'type': 'action', 'commandId': 'broken',
      'expectedRevision': 0, 'move': 'stand',
    });
    expect(failed['type'], 'error');
    expect(failed['message'], 'Request failed');
    expect((await send({'type': 'ping'}))['type'], 'pong');
  });
}
