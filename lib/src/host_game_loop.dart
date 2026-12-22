import 'blackjack_session.dart';
import 'host_deferred_departures.dart';
import 'host_disconnect_expiry.dart';
import 'host_revision.dart';
import 'host_round_cleanup.dart';
import 'host_session_coordinator.dart';
import 'host_settlement_recovery.dart';
import 'reconnection_grace.dart';

/// A host-owned control point for the CURRENT round. No network or UI code.
/// Recreate for each new round; use one shared HostRevision and grace tracker.
/// Funding still requires the active players' explicit approvals.
class HostGameLoop {
  final BlackjackSession session;
  final HostSessionCoordinator coordinator;
  final ReconnectionGraceTracker grace;
  final HostDeferredDepartures departures;
  late final HostDisconnectExpiry disconnectExpiry;
  late final HostRoundCleanup cleanup;
  HostSettlementRecovery? _recovery;
  bool _closedRound = false;

  HostGameLoop(this.session, this.coordinator, this.grace)
      : departures = HostDeferredDepartures(_requireRound(session)) {
    if (!identical(coordinator.session, session)) {
      throw ArgumentError('Coordinator must manage this session');
    }
    disconnectExpiry = HostDisconnectExpiry(
        grace, departures, coordinator.revisions);
    cleanup = HostRoundCleanup(
        session, departures, grace, coordinator.revisions);
  }

  static dynamic _requireRound(BlackjackSession session) {
    final round = session.currentRound;
    if (round == null) throw StateError('No current round');
    return round;
  }

  HostRevision get revisions => coordinator.revisions;
  HostSettlementRecovery? get recovery => _recovery;

  /// Apply player decision timers and expired reconnect windows.
  /// Does not automatically approve charges to connected players.
  void poll() {
    if (_closedRound) return;
    coordinator.poll();
    disconnectExpiry.poll();
    _syncRecovery();
  }

  /// Create a fresh recovery decision window for each pending settlement,
  /// including a separate window if a side bet settles before the main hand.
  HostSettlementRecovery? _syncRecovery() {
    final round = session.currentRound;
    if (round == null || !round.isSettlementPending) {
      _recovery = null;
      return null;
    }
    if (_recovery == null || _recovery!.isCompleted) {
      _recovery = HostSettlementRecovery(round);
      for (final entry in departures.pending.entries) {
        if (entry.value == DeferredDepartureReason.expiredDisconnect) {
          _recovery!.expireDisconnectedPlayer(entry.key);
        } else {
          _recovery!.forfeitAndLeave(entry.key);
        }
      }
    }
    return _recovery;
  }

  /// Host calls this after an authenticated player explicitly chooses
  /// Forfeit & Leave. It is not the normal Color Up action.
  void forfeitAndLeave(String playerId) {
    final recovery = _syncRecovery();
    if (recovery == null) {
      throw StateError('No settlement requiring recovery');
    }
    recovery.forfeitAndLeave(playerId);
    departures.schedule(playerId, DeferredDepartureReason.forfeitAndLeave);
    revisions.advance();
  }

  /// Only settle once the current plan is fully funded and approved.
  bool settleIfApproved() {
    final recovery = _syncRecovery();
    if (recovery == null || !recovery.canCommit) return false;
    recovery.commit();
    session.observeRoundStatus();
    revisions.advance();
    return true;
  }

  /// Once all wagers are settled, finish the round and remove departures.
  /// Returns null if the round is not ready yet.
  Map<String, int>? finishIfReady() {
    if (_closedRound || session.phase != SessionPhase.roundSettled) return null;
    final shares = cleanup.finish();
    _closedRound = true;
    return shares;
  }
}
