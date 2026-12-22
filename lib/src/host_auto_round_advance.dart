import 'blackjack_session.dart';
import 'host_session_coordinator.dart';

/// Host-owned round boundary. Call from the host event loop after actions,
/// settlements or timeouts. Never automatically debit players for reserve.
class HostAutoRoundAdvance {
  final BlackjackSession session;
  final HostSessionCoordinator coordinator;

  HostAutoRoundAdvance(this.session, this.coordinator) {
    if (!identical(session, coordinator.session)) {
      throw ArgumentError('Coordinator must manage this session');
    }
  }

  /// Returns true only when a settled round was closed. A fresh betting window
  /// opens when the reserve and seating requirements permit it.
  /// If reserve replenishment is required, the host must arrange approval first.
  bool advanceIfReady() {
    if (session.phase != SessionPhase.roundSettled) return false;
    coordinator.completeRound();
    final pool = session.pool;
    if (pool.isClosed || pool.needsReplenishment || pool.isBetting) {
      return true;
    }
    final seats = pool.members.map((member) => member.id).toList();
    if (seats.isNotEmpty && seats.length <= session.config.maxSeats &&
        (seats.length <= 2 || session.config.decks >= 2)) {
      coordinator.openBetting(seats);
    }
    return true;
  }
}
