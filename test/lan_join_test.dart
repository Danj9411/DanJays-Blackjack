import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('private invitation joins a seat once and rejects replay', () async {
    final invites = LanInvites();
    final token = invites.issue('alice');
    final host = await LanHost.start(invites: invites);
    try {
      final first = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final second = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final a = first.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        first.write('${jsonEncode({'type': 'join', 'invite': token})}\n');
        expect(jsonDecode(await a), {'type': 'joined', 'playerId': 'alice'});
        expect(host.joinedCount, 1);
        final b = second.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        second.write('${jsonEncode({'type': 'join', 'invite': token})}\n');
        expect(jsonDecode(await b),
            {'type': 'error', 'message': 'Invalid invitation'});
        expect(host.joinedCount, 1);
      } finally {
        first.destroy();
        second.destroy();
      }
    } finally {
      await host.close();
    }
  });

  test('invalid token and client-supplied player ID do not grant a seat', () async {
    final host = await LanHost.start();
    try {
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final response = socket.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        socket.write('{"type":"join","invite":"guess","playerId":"admin"}\n');
        expect(jsonDecode(await response),
            {'type': 'error', 'message': 'Unsupported request'});
        expect(host.joinedCount, 0);
      } finally {
        socket.destroy();
      }
    } finally {
      await host.close();
    }
  });
}
