import 'blackjack_session.dart';
import 'host_command_gateway.dart';
import 'host_revision.dart';
import 'reconnection_grace.dart';
import 'session_events.dart';
import 'table_projection.dart';

/// A viewer-safe reconnect result. Sequence is the latest global event cursor,
/// including events omitted from this player's filtered event list.
class HostReconnectSnapshot {
  final int revision;
  final int latestSequence;
  final TableView view;
  final List<SessionEvent> events;
  const HostReconnectSnapshot(this.revision, this.latestSequence,
      this.view, this.events);
}

/// Host-side reconnection coordinator. The caller MUST authenticate the
/// returning connection and construct its HostSeatBinding from trusted identity
/// data, never a player ID supplied by an untrusted reconnect request.
/// No bankrolls, wagers or turns are changed by disconnect/reconnect.
class HostReconnection {
  final BlackjackSession session;
  final HostRevision revisions;
  final ReconnectionGraceTracker grace;

  HostReconnection(this.session, this.revisions,
      {ReconnectionGraceTracker? grace})
      : grace = grace ?? ReconnectionGraceTracker();

  void disconnect(HostSeatBinding seat) {
    _validateSeat(seat);
    grace.disconnect(seat.playerId);
  }

  HostReconnectSnapshot reconnect(HostSeatBinding seat,
      {int afterSequence = 0}) {
    _validateSeat(seat);
    if (afterSequence < 0 || afterSequence > session.events.length) {
      throw ArgumentError.value(afterSequence, 'afterSequence');
    }
    if (!grace.reconnect(seat.playerId)) {
      throw StateError('Reconnection grace unavailable or expired');
    }
    final events = session.eventsAfter(afterSequence)
        .where((event) => event.playerId == null ||
            event.playerId == seat.playerId)
        .toList(growable: false);
    return HostReconnectSnapshot(
      revisions.value,
      session.events.length,
      TableProjection.forPlayer(session, seat.playerId),
      List.unmodifiable(events),
    );
  }

  void _validateSeat(HostSeatBinding seat) {
    if (!session.pool.members.any((member) => member.id == seat.playerId)) {
      throw ArgumentError.value(seat.playerId, 'playerId', 'Unknown seat');
    }
  }
}
