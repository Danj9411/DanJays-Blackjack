import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('oversized message without newline disconnects peer', () async {
    final host = await LanHost.start();
    addTearDown(host.close);
    final bad = await Socket.connect(host.address, host.port);
    addTearDown(bad.destroy);
    final closed = Completer<void>();
    bad.listen((_) {}, onDone: () {
      if (!closed.isCompleted) {
        closed.complete();
      }
    }, onError: (Object _) {
      if (!closed.isCompleted) {
        closed.complete();
      }
    });
    bad.write('x' * 4097);
    await bad.flush();
    await closed.future.timeout(const Duration(seconds: 3));
    final good = await Socket.connect(host.address, host.port);
    addTearDown(good.destroy);
    final response = good.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).first;
    good.write('{"type":"ping"}\n');
    expect(jsonDecode(await response)['type'], 'pong');
  });

  test('fragmented valid request is processed only after newline', () async {
    final host = await LanHost.start();
    addTearDown(host.close);
    final socket = await Socket.connect(host.address, host.port);
    addTearDown(socket.destroy);
    final response = socket.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).first;
    socket.write('{"type":');
    await socket.flush();
    socket.write('"ping"}\r\n');
    expect(jsonDecode(await response)['type'], 'pong');
  });
}
