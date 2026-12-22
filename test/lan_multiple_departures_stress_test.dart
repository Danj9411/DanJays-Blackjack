import 'dart:convert';
import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

Future<Map<String, dynamic>> send(Socket socket, Stream<String> lines,
    Map<String, dynamic> request) async {
  final reply = lines.first;
  socket.write('${jsonEncode(request)}\n');
  return Map<String, dynamic>.from(jsonDecode(await reply));
}

Stream<String> responses(Socket socket) => socket.cast<List<int>>()
    .transform(utf8.decoder).transform(const LineSplitter())
    .asBroadcastStream();

void main() {
  test('two LAN disconnects expire together, settle, and leave exactly once', () async {
    var now = DateTime.utc(2026, 1, 1);
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 100);
    pool.join('bob', isHuman: true, balanceUnits: 100);
    // Both players lose to dealer 19, avoiding a funding pause.
    final session = BlackjackSession(pool, Shoe.ordered([
      const PlayingCard(1, Rank.ten, Suit.clubs),
      const PlayingCard(2, Rank.ten, Suit.hearts),
      const PlayingCard(3, Rank.nine, Suit.spades),
      const PlayingCard(4, Rank.seven, Suit.diamonds),
      const PlayingCard(5, Rank.eight, Suit.clubs),
      const PlayingCard(6, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('alice'), RoundSeat('bob')],
        {'alice': 5, 'bob': 5});
    final escrow = Map<String, int>.of(session.currentRound!.wagers.escrow);
    final policy = LanReconnectPolicy(grace: ReconnectionGraceTracker(clock: () => now));
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, reconnectPolicy: policy);
    try {
      final alice = await Socket.connect(managed.address, managed.port);
      final bob = await Socket.connect(managed.address, managed.port);
      expect((await send(alice, responses(alice),
          {'type': 'join', 'invite': invites.issue('alice')}))['type'], 'joined');
      expect((await send(bob, responses(bob),
          {'type': 'join', 'invite': invites.issue('bob')}))['type'], 'joined');
      await alice.close();
      await bob.close();
      await alice.done;
      await bob.done;
      for (var i = 0; i < 100 && managed.host.joinedCount != 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(managed.host.joinedCount, 0);
      expect(policy.grace.deadlines.keys.toSet(), {'alice', 'bob'});
      now = now.add(const Duration(seconds: 40));
      managed.ticker.tick();
      final loop = managed.ticker.recovery.currentLoop!;
      expect(loop.departures.pending.keys.toSet(), {'alice', 'bob'});
      final revision = loop.revisions.value;
      managed.ticker.tick();
      expect(loop.revisions.value, revision);
      expect(session.currentRound!.wagers.escrow, escrow);
      expect(pool.members.length, 2);
      session.act('alice', PlayerAction.stand);
      session.act('bob', PlayerAction.stand);
      expect(session.phase, SessionPhase.roundSettled);
      managed.ticker.tick();
      expect(session.completedRounds, 1);
      expect(pool.members, isEmpty);
      expect(pool.inactiveHumanBalances.keys.toSet(), {'alice', 'bob'});
      final balances = Map<String, int>.of(pool.inactiveHumanBalances);
      managed.ticker.tick();
      expect(session.completedRounds, 1);
      expect(pool.inactiveHumanBalances, balances);
      expect(session.isBettingOpen, isFalse);
    } finally {
      await managed.close();
    }
  });

  test('two capped departures redistribute shortage without moving money', () {
    const participants = [
      SettlementRecoveryMember('alice', 100),
      SettlementRecoveryMember('bob', 8,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      SettlementRecoveryMember('carol', 12,
          status: SettlementRecoveryStatus.forfeitAndLeave),
      SettlementRecoveryMember('dan', 100),
    ];
    final first = SettlementRecoveryPlan.calculate(100, participants);
    final repeated = SettlementRecoveryPlan.calculate(100, participants);
    expect(first.contributions, {
      'alice': 40, 'bob': 8, 'carol': 12, 'dan': 40,
    });
    expect(first.contributions, repeated.contributions);
    expect(first.isFundable, isTrue);
    expect(first.uncoveredUnits, 0);
    expect(first.contributions.values.reduce((a, b) => a + b), 100);
    final insolvent = SettlementRecoveryPlan.calculate(100, const [
      SettlementRecoveryMember('bob', 8,
          status: SettlementRecoveryStatus.disconnectedGraceExpired),
      SettlementRecoveryMember('carol', 12,
          status: SettlementRecoveryStatus.forfeitAndLeave),
    ]);
    expect(insolvent.contributions, {'bob': 8, 'carol': 12});
    expect(insolvent.uncoveredUnits, 80);
    expect(insolvent.isFundable, isFalse);
    expect(insolvent.contributions.values.reduce((a, b) => a + b) +
        insolvent.uncoveredUnits, 100);
  });
}
