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

Future<void> exercise(String decision, {int? units}) async {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('alice', isHuman: true, balanceUnits: 28);
  final session = BlackjackSession(pool, Shoe.ordered([
    const PlayingCard(1, Rank.ten, Suit.hearts),
    const PlayingCard(2, Rank.seven, Suit.hearts),
    const PlayingCard(3, Rank.nine, Suit.hearts),
    const PlayingCard(4, Rank.ten, Suit.clubs),
  ]));
  session.openBetting(['alice']);
  session.submitBet('alice', 5);
  session.submitSideBet('alice', 5);
  final funded = session.markReady('alice')!;
  final escrow = Map<String, int>.of(funded.wagers.escrow);
  final balance = funded.wagers.balances['alice'];
  final invites = LanInvites();
  final managed = await LanManagedSessionHost.start(session, invites: invites);
  final socket = await Socket.connect(managed.address, managed.port);
  try {
    final lines = socket.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).asBroadcastStream();
    final request = {
      'type': 'settlement_decision', 'commandId': 'choice',
      'expectedRevision': 0, 'decision': decision,
      if (units != null) 'units': units,
    };
    expect((await send(socket, lines, request))['message'], 'Join required');
    expect((await send(socket, lines, {
      'type': 'join', 'invite': invites.issue('alice'),
    }))['type'], 'joined');
    expect((await send(socket, lines, {...request, 'playerId': 'bob'}))['type'],
        'error');
    expect((await send(socket, lines, request))['type'],
        'settlement_decision_accepted');
    expect((await send(socket, lines, request))['type'],
        'settlement_decision_accepted');
    expect((await send(socket, lines, {...request, 'commandId': 'stale'}))['type'],
        'error');
    expect(funded.wagers.escrow, escrow);
    expect(funded.wagers.balances['alice'], balance);
    if (decision == 'requestAddFunds') {
      expect(managed.decisions.requestedDeposits, {'alice': units});
      expect(managed.ticker.recovery.currentLoop!.settleIfApproved(), isFalse);
    } else {
      expect(managed.ticker.recovery.currentLoop!.departures.pending['alice'],
          DeferredDepartureReason.forfeitAndLeave);
      expect(pool.members.length, 1);
    }
  } finally {
    socket.destroy();
    await managed.close();
  }
}

void main() {
  test('LAN Add Funds request is recorded without creating money', () async {
    await exercise('requestAddFunds', units: 50);
  });
  test('LAN Forfeit and Leave is scheduled once without removing active wager', () async {
    await exercise('forfeitAndLeave');
  });
}
