import 'dart:io';

import 'ai_player.dart';
import 'blackjack_session.dart';
import 'host_session_commands.dart';
import 'host_session_coordinator.dart';
import 'lan_ai_driver.dart';
import 'lan_host.dart';
import 'lan_invites.dart';
import 'lan_reconnect_policy.dart';
import 'lan_recovery_ticker.dart';
import 'lan_recovery_view.dart';
import 'lan_round_recovery.dart';
import 'lan_session_host.dart';
import 'lan_settlement_approval_gateway.dart';
import 'lan_settlement_decision_gateway.dart';

/// A player-hosted LAN game with recovery checks tied to server lifetime.
/// This is an opt-in entry point; existing LanSessionHost.start is unchanged.
class LanManagedSessionHost {
  final LanHost host;
  final LanRecoveryTicker ticker;
  final LanReconnectPolicy reconnectPolicy;
  final LanSettlementDecisionGateway decisions;
  bool _closed = false;

  LanManagedSessionHost._(this.host, this.ticker, this.reconnectPolicy,
      this.decisions);

  static Future<LanManagedSessionHost> start(BlackjackSession session, {
    InternetAddress? address,
    int port = 0,
    LanInvites? invites,
    HostSessionCommands? commands,
    LanReconnectPolicy? reconnectPolicy,
    Duration checkInterval = const Duration(seconds: 1),
    bool autoSettleApproved = false,
    Iterable<AiPlayerController> aiPlayers = const [],
  }) async {
    final sharedCommands = commands ?? HostSessionCommands(session);
    if (!identical(sharedCommands.session, session)) {
      throw ArgumentError('Commands must belong to this session');
    }
    final ai = LanAiDriver(session, sharedCommands, aiPlayers);
    final policy = reconnectPolicy ?? LanReconnectPolicy();
    final coordinator = HostSessionCoordinator(
        session, revisions: sharedCommands.revisions);
    final recovery = LanRoundRecovery(session, coordinator, policy);
    final approvals = LanSettlementApprovalGateway(recovery);
    final decisions = LanSettlementDecisionGateway(recovery);
    final ticker = LanRecoveryTicker(
      recovery,
      interval: checkInterval,
      driveAi: aiPlayers.isEmpty ? null : ai.tick,
      // Opt-in. HostGameLoop refuses settlement unless the complete current
      // contribution plan has been funded and explicitly approved.
      settleApproved: autoSettleApproved
          ? () => recovery.currentLoop?.settleIfApproved() ?? false
          : null,
      afterRoundClosed: () {
        final pool = session.pool;
        if (pool.isClosed || pool.needsReplenishment || pool.isBetting ||
            session.currentRound != null) {
          return;
        }
        final seats = pool.members.map((member) => member.id).toList();
        if (seats.isEmpty || seats.length > session.config.maxSeats ||
            (seats.length > 2 && session.config.decks < 2)) {
          return;
        }
        coordinator.openBetting(seats);
      },
    );
    final host = await LanSessionHost.start(session,
        address: address,
        port: port,
        invites: invites,
        commands: sharedCommands,
        reconnectPolicy: policy,
        submitSettlementApproval: (seat, request) {
          if (request['type'] == 'get_recovery') {
            final view = LanRecoveryView.forPlayer(recovery, decisions, seat);
            return {
              'type': 'recovery_status',
              'revision': sharedCommands.revision,
              'pending': view.pending,
              'contributionUnits': view.contributionUnits,
              'approvalRequired': view.approvalRequired,
              'approved': view.approved,
              'requiresFundingDecision': view.requiresFundingDecision,
              'requestedDepositUnits': view.requestedDepositUnits,
              'waitingForOtherPlayers': view.waitingForOtherPlayers,
              'planFundable': view.planFundable,
            };
          }
          if (request['type'] == 'settlement_decision') {
            final revision = decisions.submit(
              seat,
              request['commandId'] as String,
              request['expectedRevision'] as int,
              request['decision'] as String,
              units: request['units'] is int ? request['units'] as int : 0,
            );
            return {
              'type': 'settlement_decision_accepted',
              'commandId': request['commandId'],
              'revision': revision,
            };
          }
          final revision = approvals.approve(
            seat,
            request['commandId'] as String,
            request['expectedRevision'] as int,
            request['units'] as int,
          );
          return {
            'type': 'settlement_approval_accepted',
            'commandId': request['commandId'],
            'revision': revision,
          };
        });
    try {
      ticker.start();
    } catch (_) {
      await host.close();
      rethrow;
    }
    return LanManagedSessionHost._(host, ticker, policy, decisions);
  }

  int get port => host.port;
  InternetAddress get address => host.address;
  bool get isRunning => !_closed && ticker.isRunning;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    ticker.stop();
    await host.close();
  }
}
