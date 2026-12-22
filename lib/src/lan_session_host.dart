import 'dart:io';

import 'blackjack_session.dart';
import 'host_auto_round_advance.dart';
import 'host_command_gateway.dart';
import 'host_session_commands.dart';
import 'host_session_coordinator.dart';
import 'insurance_settlement.dart';
import 'lan_host.dart';
import 'lan_invites.dart';
import 'lan_reconnect_policy.dart';
import 'rules.dart';
import 'table_projection.dart';

/// LAN bridge to a live host-owned session. Retain one command coordinator
/// for the lifetime of the game so command IDs cannot be applied twice.
class LanSessionHost {
  static Future<LanHost> start(BlackjackSession session, {
    InternetAddress? address,
    int port = 0,
    LanInvites? invites,
    HostSessionCommands? commands,
    bool autoAdvanceRounds = false,
    LanReconnectPolicy? reconnectPolicy,
    Map<String, dynamic> Function(String, Map<String, dynamic>)? submitSettlementApproval,
  }) {
    final coordinator = commands ?? HostSessionCommands(session);
    if (!identical(coordinator.session, session)) {
      throw ArgumentError('Commands must belong to this session');
    }
    final reconnect = reconnectPolicy ?? LanReconnectPolicy();
    final advance = autoAdvanceRounds
        ? HostAutoRoundAdvance(session,
            HostSessionCoordinator(session, revisions: coordinator.revisions))
        : null;
    return LanHost.start(
      address: address,
      port: port,
      invites: invites,
      admitPlayer: reconnect.accept,
      playerDisconnected: reconnect.disconnected,
      tableForPlayer: (playerId) => TableProjection.forPlayer(session, playerId),
      currentRevision: () => coordinator.revision,
      submitSettlementApproval: submitSettlementApproval,
      afterAcceptedCommand: advance == null ? null : () {
        advance.advanceIfReady();
      },
      submitAction: (playerId, request) {
        final moveName = request['move'] as String;
        final moves = PlayerAction.values.where((a) => a.name == moveName);
        if (moves.length != 1) throw ArgumentError('Unknown move');
        final receipt = coordinator.submit(
          HostSeatBinding(playerId),
          SessionCommandRequest(
            commandId: request['commandId'] as String,
            expectedRevision: request['expectedRevision'] as int,
            kind: SessionCommandKind.action,
            action: moves.single,
          ),
        );
        return {
          'type': 'action_accepted',
          'commandId': receipt.commandId,
          'revision': receipt.revision,
        };
      },
      submitSessionCommand: (playerId, request) {
        final kindName = request['kind'] as String;
        const permitted = {
          SessionCommandKind.submitBet, SessionCommandKind.withdrawBet,
          SessionCommandKind.submitSideBet, SessionCommandKind.withdrawSideBet,
          SessionCommandKind.ready, SessionCommandKind.unready,
          SessionCommandKind.insurance,
        };
        final matches = permitted.where((kind) => kind.name == kindName);
        if (matches.length != 1) throw ArgumentError('Unsupported command');
        final kind = matches.single;
        final hasUnits = request.containsKey('units');
        final hasChoice = request.containsKey('choice');
        final needsUnits = kind == SessionCommandKind.submitBet ||
            kind == SessionCommandKind.submitSideBet;
        final needsChoice = kind == SessionCommandKind.insurance;
        if (hasUnits != needsUnits || hasChoice != needsChoice ||
            (needsUnits && (request['units'] is! int || (request['units'] as int) <= 0)) ||
            (needsChoice && request['choice'] is! String)) {
          throw ArgumentError('Invalid command payload');
        }
        InsuranceChoice? insurance;
        if (needsChoice) {
          final choices = InsuranceChoice.values.where(
              (choice) => choice.name == request['choice']);
          if (choices.length != 1) throw ArgumentError('Invalid insurance choice');
          insurance = choices.single;
        }
        final receipt = coordinator.submit(
          HostSeatBinding(playerId),
          SessionCommandRequest(
            commandId: request['commandId'] as String,
            expectedRevision: request['expectedRevision'] as int,
            kind: kind,
            units: needsUnits ? request['units'] as int : null,
            insurance: insurance,
          ),
        );
        return {
          'type': 'command_accepted',
          'commandId': receipt.commandId,
          'revision': receipt.revision,
        };
      },
    );
  }
}
