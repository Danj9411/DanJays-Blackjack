import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> message) async {
  final response = lines.first;
  socket.write('${jsonEncode(message)}\n');
  return Map<String, dynamic>.from(jsonDecode(await response));
}

Map<String, dynamic> command(String id, int revision, String kind,
    {int? units, String? choice}) => {
  'type': 'session_command',
  'commandId': id,
  'expectedRevision': revision,
  'kind': kind,
  if (units != null) 'units': units,
  if (choice != null) 'choice': choice,
};

void main() {
  test('remote bets and readiness apply once to the correct seats', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    pool.join('bob', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['alice', 'bob']);
    final invites = LanInvites();
    final aToken = invites.issue('alice');
    final bToken = invites.issue('bob');
    final host = await LanSessionHost.start(session, invites: invites);
    final a = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    final b = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final al = a.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      final bl = b.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(a, al, command('unauthorized', 0, 'submitBet', units: 5)))['message'], 'Join required');
      await send(a, al, {'type': 'join', 'invite': aToken});
      await send(b, bl, {'type': 'join', 'invite': bToken});
      expect((await send(a, al, command('a-bet', 0, 'submitBet', units: 5)))['revision'], 1);
      expect((await send(a, al, command('a-bet', 0, 'submitBet', units: 5)))['revision'], 1);
      expect((await send(b, bl, command('stale', 0, 'submitBet', units: 5)))['message'], 'Action rejected');
      expect((await send(b, bl, command('b-bet', 1, 'submitBet', units: 5)))['revision'], 2);
      expect(session.submittedBets, {'alice': 5, 'bob': 5});
      expect((await send(a, al, command('a-ready', 2, 'ready')))['revision'], 3);
      expect((await send(b, bl, command('b-ready', 3, 'ready')))['revision'], 4);
      expect(session.currentRound, isNotNull);
      expect(session.isBettingOpen, isFalse);
      expect((await send(a, al, {'type': 'get_table'}))['revision'], 4);
    } finally {
      a.destroy();
      b.destroy();
      await host.close();
    }
  });

  test('remote insurance decline advances a live round once', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace), c(3, Rank.nine),
      c(4, Rank.six), c(5, Rank.ten),
    ]));
    session.startRound([RoundSeat('alice')], {'alice': 5});
    expect(session.phase, SessionPhase.insuranceDecision);
    final invites = LanInvites();
    final token = invites.issue('alice');
    final host = await LanSessionHost.start(session, invites: invites);
    final socket = await Socket.connect(InternetAddress.loopbackIPv4, host.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      await send(socket, lines, {'type': 'join', 'invite': token});
      expect((await send(socket, lines, command('insurance', 0, 'insurance', choice: 'none')))['revision'], 1);
      expect(session.phase, SessionPhase.playerTurns);
      expect((await send(socket, lines, command('insurance', 0, 'insurance', choice: 'none')))['revision'], 1);
      expect((await send(socket, lines, command('bad', 1, 'insurance', choice: 'unknown')))['message'], 'Invalid request');
      expect(session.phase, SessionPhase.playerTurns);
    } finally {
      socket.destroy();
      await host.close();
    }
  });
}
