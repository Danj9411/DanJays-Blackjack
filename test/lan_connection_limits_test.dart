import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('oversized complete message closes only offending socket', () async {
    final host = await LanHost.start();
    addTearDown(host.close);
    final bad = await Socket.connect(host.address, host.port);
    final closed = Completer<void>();
    bad.listen((_) {}, onDone: () => closed.complete(),
        onError: (Object _) {
          if (!closed.isCompleted) closed.complete();
        });
    bad.write('${'x' * 4097}\n');
    await closed.future.timeout(const Duration(seconds: 3));
    bad.destroy();

    final good = await Socket.connect(host.address, host.port);
    addTearDown(good.destroy);
    final reply = good.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).first;
    good.write('{"type":"ping"}\n');
    expect(jsonDecode(await reply)['type'], 'pong');
  });

  test('interrupted joined connection notifies host and other clients continue', () async {
    final invites = LanInvites();
    final disconnected = Completer<String>();
    var calls = 0;
    final host = await LanHost.start(
      invites: invites,
      playerDisconnected: (seat) {
        calls++;
        if (!disconnected.isCompleted) disconnected.complete(seat);
      },
    );
    addTearDown(host.close);
    final first = await Socket.connect(host.address, host.port);
    final lines = first.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).asBroadcastStream();
    final joined = lines.first;
    first.write('${jsonEncode({'type': 'join', 'invite': invites.issue('alice')})}\n');
    expect(jsonDecode(await joined)['type'], 'joined');
    first.destroy();
    expect(await disconnected.future.timeout(const Duration(seconds: 3)), 'alice');
    expect(calls, 1);

    final second = await Socket.connect(host.address, host.port);
    addTearDown(second.destroy);
    final response = second.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).first;
    second.write('{"type":"ping"}\n');
    expect(jsonDecode(await response)['type'], 'pong');
  });
}
