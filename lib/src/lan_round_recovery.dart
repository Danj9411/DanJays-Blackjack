import 'blackjack_session.dart';
import 'host_game_loop.dart';
import 'host_session_coordinator.dart';
import 'lan_reconnect_policy.dart';

/// Connects LAN socket grace tracking to the existing host-owned round loop.
/// Call poll() from the host's scheduler. Never bypass settlement approval.
class LanRoundRecovery {
  final BlackjackSession session;
  final HostSessionCoordinator coordinator;
  final LanReconnectPolicy reconnectPolicy;
  HostGameLoop? _loop;

  LanRoundRecovery(this.session, this.coordinator, this.reconnectPolicy) {
    if (!identical(session, coordinator.session)) {
      throw ArgumentError('Coordinator must manage this session');
    }
  }

  HostGameLoop? get currentLoop => _loop;

  /// Reuses the LAN reconnection grace tracker, so a successful reconnect
  /// clears the same deadline that the host checks for departure.
  void poll() {
    final round = session.currentRound;
    if (round == null) {
      _loop = null;
      coordinator.poll();
      return;
    }
    if (_loop == null ||
        !identical(_loop!.departures.fundedRound, round)) {
      _loop = HostGameLoop(session, coordinator, reconnectPolicy.grace);
    }
    _loop!.poll();
  }

  /// Only a fully settled round may close; pending departures are applied
  /// by HostRoundCleanup. This does not create a new round or charge players.
  Map<String, int>? finishIfReady() {
    final loop = _loop;
    if (loop == null) return null;
    return loop.finishIfReady();
  }
}
