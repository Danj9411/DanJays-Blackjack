import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('two local clients can ping the same host independently', () async {
    final host = await LanHost.start();
    try {
      final first = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final second = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final firstReply = first.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        final secondReply = second.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        first.write('{"type":"ping"}\n');
        second.write('{"type":"ping"}\n');
        expect(jsonDecode(await firstReply), {'type': 'pong', 'protocol': 1});
        expect(jsonDecode(await secondReply), {'type': 'pong', 'protocol': 1});
      } finally {
        first.destroy();
        second.destroy();
      }
    } finally {
      await host.close();
    }
  });

  test('gameplay requests are not accepted before identity is implemented', () async {
    final host = await LanHost.start();
    try {
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final response = socket.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).first;
        socket.write('{"type":"hit","playerId":"other"}\n');
        expect(jsonDecode(await response),
            {'type': 'error', 'message': 'Unsupported request'});
      } finally {
        socket.destroy();
      }
    } finally {
      await host.close();
    }
  });
}
