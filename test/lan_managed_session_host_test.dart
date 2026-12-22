import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('managed player host starts LAN checks and stops them on close', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice']);
    final managed = await LanManagedSessionHost.start(session);
    addTearDown(managed.close);
    expect(managed.isRunning, isTrue);
    final socket = await Socket.connect(managed.address, managed.port);
    addTearDown(socket.destroy);
    final response = socket.cast<List<int>>()
        .transform(utf8.decoder).transform(const LineSplitter()).first;
    socket.write('${jsonEncode({'type': 'ping'})}\n');
    expect((jsonDecode(await response) as Map<String, dynamic>)['type'], 'pong');
    await managed.close();
    expect(managed.isRunning, isFalse);
    await managed.close();
  });

  test('managed host rejects invalid check interval without opening a server', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    await expectLater(
        LanManagedSessionHost.start(session, checkInterval: Duration.zero),
        throwsArgumentError);
  });
}
