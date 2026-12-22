import 'dart:io';

import 'blackjack_session.dart';
import 'host_command_gateway.dart';
import 'host_session_commands.dart';
import 'lan_host.dart';
import 'lan_invites.dart';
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
  }) {
    final coordinator = commands ?? HostSessionCommands(session);
    if (!identical(coordinator.session, session)) {
      throw ArgumentError('Commands must belong to this session');
    }
    return LanHost.start(
      address: address,
      port: port,
      invites: invites,
      tableForPlayer: (playerId) => TableProjection.forPlayer(session, playerId),
      currentRevision: () => coordinator.revision,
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
    );
  }
}
