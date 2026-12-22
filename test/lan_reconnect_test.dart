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
  test('fresh host invitation restores seat within grace without changing money', () async {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    final invites = LanInvites();
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final original = invites.issue('alice');
    final host = await LanSessionHost.start(session,
        invites: invites, reconnectPolicy: policy);
    try {
      final first = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final firstLines = first.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(first, firstLines, {'type': 'join', 'invite': original}))['type'], 'joined');
      final balance = pool.members.single.balanceUnits;
      await first.close();
      await first.done;
      for (var i = 0; i < 50 && host.joinedCount != 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(host.joinedCount, 0);
      expect(policy.grace.isWithinGrace('alice'), isTrue);
      final second = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final secondLines = second.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).asBroadcastStream();
        expect((await send(second, secondLines, {'type': 'join', 'invite': original}))['message'], 'Invalid invitation');
        final fresh = invites.issue('alice');
        expect((await send(second, secondLines, {'type': 'join', 'invite': fresh}))['type'], 'joined');
        expect(policy.grace.deadlines, isEmpty);
        expect((await send(second, secondLines, {'type': 'get_table'}))['viewerBalanceUnits'], balance);
        expect(pool.members.single.balanceUnits, balance);
      } finally {
        second.destroy();
      }
    } finally {
      await host.close();
    }
  });

  test('expired grace rejects fresh invitation without touching bankroll', () async {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final balanceAfterBuyIn = pool.members.single.balanceUnits;
    final potAfterBuyIn = pool.potUnits;
    final session = BlackjackSession(pool, Shoe(4));
    final invites = LanInvites();
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final host = await LanSessionHost.start(session,
        invites: invites, reconnectPolicy: policy);
    try {
      final first = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      final firstLines = first.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      await send(first, firstLines, {'type': 'join', 'invite': invites.issue('alice')});
      await first.close();
      await first.done;
      for (var i = 0; i < 50 && host.joinedCount != 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(host.joinedCount, 0);
      now = now.add(const Duration(seconds: 40));
      final second = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
      try {
        final lines = second.cast<List<int>>().transform(utf8.decoder)
            .transform(const LineSplitter()).asBroadcastStream();
        final reply = await send(second, lines, {'type': 'join', 'invite': invites.issue('alice')});
        expect(reply['message'], 'Invalid invitation');
        expect(pool.members.single.balanceUnits, balanceAfterBuyIn);
        expect(pool.potUnits, potAfterBuyIn);
      } finally {
        second.destroy();
      }
    } finally {
      await host.close();
    }
  });
}
