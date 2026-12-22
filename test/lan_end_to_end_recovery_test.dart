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

void main() {
  test('LAN request, host-verified deposit, approval and automatic settlement', () async {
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
    expect(funded.isSettlementPending, isTrue);
    final invites = LanInvites();
    final managed = await LanManagedSessionHost.start(session,
        invites: invites, autoSettleApproved: true);
    final socket = await Socket.connect(managed.address, managed.port);
    try {
      final lines = socket.cast<List<int>>().transform(utf8.decoder)
          .transform(const LineSplitter()).asBroadcastStream();
      expect((await send(socket, lines, {
        'type': 'join', 'invite': invites.issue('alice'),
      }))['type'], 'joined');
      final originalBalance = funded.wagers.balances['alice']!;
      final originalPot = pool.potUnits;
      final escrow = Map<String, int>.of(funded.wagers.escrow);
      final firstRevision = (await send(socket, lines,
          {'type': 'get_table'}))['revision'] as int;
      final request = {
        'type': 'settlement_decision', 'commandId': 'fund-request',
        'expectedRevision': firstRevision, 'decision': 'requestAddFunds',
        'units': 50,
      };
      expect((await send(socket, lines, request))['type'],
          'settlement_decision_accepted');
      expect((await send(socket, lines, request))['type'],
          'settlement_decision_accepted');
      expect(managed.decisions.requestedDeposits, {'alice': 50});
      managed.ticker.tick();
      expect(funded.wagers.balances['alice'], originalBalance);
      expect(pool.potUnits, originalPot);
      expect(funded.wagers.escrow, escrow);
      expect(funded.isSettlementPending, isTrue);
      expect(() => managed.decisions.confirmVerifiedDeposit('alice', 49),
          throwsStateError);
      expect(funded.wagers.balances['alice'], originalBalance);

      // This call is host-only. The hosting application must independently
      // verify that the deposit was actually received before invoking it.
      managed.decisions.confirmVerifiedDeposit('alice', 50);
      expect(funded.wagers.balances['alice'], originalBalance + 50);
      expect(() => managed.decisions.confirmVerifiedDeposit('alice', 50),
          throwsStateError);
      managed.ticker.tick();
      expect(funded.isSettlementPending, isTrue);
      expect(funded.wagers.balances['alice'], originalBalance + 50);

      final revision = (await send(socket, lines,
          {'type': 'get_table'}))['revision'] as int;
      final approval = {
        'type': 'settlement_approval', 'commandId': 'approve-funding',
        'expectedRevision': revision, 'units': 35,
      };
      expect((await send(socket, lines, approval))['type'],
          'settlement_approval_accepted');
      expect((await send(socket, lines, approval))['type'],
          'settlement_approval_accepted');
      expect(funded.wagers.balances['alice'], originalBalance + 50);
      managed.ticker.tick();
      expect(funded.areSideBetsSettled, isTrue);
      final settledBalance = originalBalance + 50 - 35 + 50;
      expect(funded.wagers.balances['alice'], settledBalance);
      managed.ticker.tick();
      expect(funded.wagers.balances['alice'], settledBalance);
      expect((await send(socket, lines, approval))['type'], 'error');
    } finally {
      socket.destroy();
      await managed.close();
    }
  });
}
