import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('disconnect halfway through a command never executes that command', () async {
    final invites = LanInvites();
    final disconnected = Completer<String>();
    var actions = 0;
    final host = await LanHost.start(
      invites: invites,
      submitAction: (_, __) {
        actions++;
        return {'type': 'action_accepted'};
      },
      playerDisconnected: (seat) {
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

    // Deliberately omit both the end of the JSON object and its newline.
    first.write('{"type":"action","commandId":"partial",');
    await first.flush();
    first.destroy();
    expect(await disconnected.future.timeout(const Duration(seconds: 3)), 'alice');
    expect(actions, 0);

    final second = await Socket.connect(host.address, host.port);
    addTearDown(second.destroy);
    final reply = second.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).first;
    second.write('{"type":"ping"}\n');
    expect(jsonDecode(await reply)['type'], 'pong');
    expect(actions, 0);
  });
}
