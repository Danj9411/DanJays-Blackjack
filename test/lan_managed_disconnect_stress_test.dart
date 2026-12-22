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

Stream<String> responses(Socket socket) => socket.cast<List<int>>()
    .transform(utf8.decoder).transform(const LineSplitter())
    .asBroadcastStream();

Future<void> disconnect(Socket socket, LanManagedSessionHost managed) async {
  await socket.close();
  await socket.done;
  for (var i = 0; i < 100 && managed.host.joinedCount != 0; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(managed.host.joinedCount, 0);
}

BlackjackSession fundedSession(PoolLedger pool) => BlackjackSession(
  pool,
  Shoe.ordered([
    const PlayingCard(1, Rank.ten, Suit.clubs),
    const PlayingCard(2, Rank.nine, Suit.hearts),
    const PlayingCard(3, Rank.seven, Suit.spades),
    const PlayingCard(4, Rank.ten, Suit.diamonds),
  ]),
);

void main() {
  test('managed host reconnects during an active wager without changing funds', () async {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = fundedSession(pool);
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final escrow = Map<String, int>.of(session.currentRound!.wagers.escrow);
    final balance = pool.members.single.balanceUnits;
    final pot = pool.potUnits;
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, reconnectPolicy: policy);
    try {
      final first = await Socket.connect(managed.address, managed.port);
      final original = invites.issue('alice');
      expect((await send(first, responses(first),
          {'type': 'join', 'invite': original}))['type'], 'joined');
      await disconnect(first, managed);
      expect(policy.grace.isWithinGrace('alice'), isTrue);
      now = now.add(const Duration(seconds: 20));
      managed.ticker.tick();
      expect(managed.ticker.recovery.currentLoop!.departures.pending, isEmpty);
      final second = await Socket.connect(managed.address, managed.port);
      try {
        final lines = responses(second);
        expect((await send(second, lines,
            {'type': 'join', 'invite': original}))['type'], 'error');
        expect((await send(second, lines,
            {'type': 'join', 'invite': invites.issue('alice')}))['type'], 'joined');
        expect(policy.grace.deadlines, isEmpty);
        expect(session.currentRound!.wagers.escrow, escrow);
        expect(pool.members.single.balanceUnits, balance);
        expect(pool.potUnits, pot);
        now = now.add(const Duration(seconds: 30));
        managed.ticker.tick();
        expect(managed.ticker.recovery.currentLoop!.departures.pending, isEmpty);
      } finally {
        second.destroy();
      }
    } finally {
      await managed.close();
    }
  });

  test('expired LAN grace queues departure once and preserves wager until settlement', () async {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    final session = fundedSession(pool);
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final escrow = Map<String, int>.of(session.currentRound!.wagers.escrow);
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, reconnectPolicy: policy);
    try {
      final first = await Socket.connect(managed.address, managed.port);
      expect((await send(first, responses(first),
          {'type': 'join', 'invite': invites.issue('alice')}))['type'], 'joined');
      await disconnect(first, managed);
      now = now.add(const Duration(seconds: 40));
      managed.ticker.tick();
      final loop = managed.ticker.recovery.currentLoop!;
      expect(loop.departures.pending['alice'],
          DeferredDepartureReason.expiredDisconnect);
      final revision = loop.revisions.value;
      managed.ticker.tick();
      expect(loop.revisions.value, revision);
      expect(session.currentRound!.wagers.escrow, escrow);
      final attempted = await Socket.connect(managed.address, managed.port);
      try {
        expect((await send(attempted, responses(attempted),
            {'type': 'join', 'invite': invites.issue('alice')}))['type'], 'error');
      } finally {
        attempted.destroy();
      }
      expect(pool.members.length, 1);
      session.act('alice', PlayerAction.stand);
      expect(session.phase, SessionPhase.roundSettled);
      managed.ticker.tick();
      expect(session.completedRounds, 1);
      expect(pool.inactiveHumanBalances.containsKey('alice'), isTrue);
      final inactive = pool.inactiveHumanBalances['alice'];
      managed.ticker.tick();
      expect(session.completedRounds, 1);
      expect(pool.inactiveHumanBalances['alice'], inactive);
    } finally {
      await managed.close();
    }
  });
}
