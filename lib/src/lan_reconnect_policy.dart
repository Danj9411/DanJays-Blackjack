import 'reconnection_grace.dart';

/// Host-side admission policy. A new invitation is required for every socket.
/// Rejoining a previously connected seat also requires unexpired grace.
class LanReconnectPolicy {
  final ReconnectionGraceTracker grace;
  final Set<String> _seen = {};

  LanReconnectPolicy({ReconnectionGraceTracker? grace})
      : grace = grace ?? ReconnectionGraceTracker();

  bool accept(String playerId) {
    if (_seen.contains(playerId)) {
      return grace.reconnect(playerId);
    }
    _seen.add(playerId);
    return true;
  }

  void disconnected(String playerId) {
    if (_seen.contains(playerId)) {
      grace.disconnect(playerId);
    }
  }
}
