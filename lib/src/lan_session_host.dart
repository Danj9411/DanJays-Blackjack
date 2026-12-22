import 'dart:io';

import 'blackjack_session.dart';
import 'lan_host.dart';
import 'lan_invites.dart';
import 'table_projection.dart';

/// Read-only LAN bridge to a live, host-owned BlackjackSession.
/// This does not enable remote gameplay commands.
class LanSessionHost {
  static Future<LanHost> start(BlackjackSession session, {
    InternetAddress? address,
    int port = 0,
    LanInvites? invites,
  }) => LanHost.start(
    address: address,
    port: port,
    invites: invites,
    tableForPlayer: (playerId) => TableProjection.forPlayer(session, playerId),
  );
}
