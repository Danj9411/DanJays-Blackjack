import 'blackjack_session.dart';
import 'funded_round.dart';
import 'host_deferred_departures.dart';
import 'host_disconnect_expiry.dart';
import 'host_revision.dart';
import 'host_round_cleanup.dart';
import 'host_session_coordinator.dart';
import 'host_settlement_recovery.dart';
import 'reconnection_grace.dart';

/// Host-owned control point for the current round. Recreate per round,
/// sharing the same revision and grace tracker with other host components.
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
    disconnectExpiry = HostDisconnectExpiry(grace, departures, coordinator.revisions);
    cleanup = HostRoundCleanup(session, departures, grace, coordinator.revisions);
  }

  static FundedRound _requireRound(BlackjackSession session) {
    final round = session.currentRound;
    if (round == null) {
      throw StateError('No current round');
    }
    return round;
  }

  HostRevision get revisions => coordinator.revisions;
  HostSettlementRecovery? get recovery => _recovery;

  /// Enforce timers and mark expired players. No unapproved charges.
  void poll() {
    if (_closedRound) return;
    coordinator.poll();
    disconnectExpiry.poll();
    _syncRecovery();
  }

  HostSettlementRecovery? _syncRecovery() {
    final round = session.currentRound;
    if (round == null || !round.isSettlementPending) {
      _recovery = null;
      return null;
    }
    if (_recovery == null || _recovery!.isCompleted) {
      _recovery = HostSettlementRecovery(round);
    }
    // A grace window may expire AFTER a recovery window was opened.
    // Apply newly departed players to that same funding calculation.
    for (final entry in departures.pending.entries) {
      if (_recovery!.pendingDepartureIds.contains(entry.key)) continue;
      if (entry.value == DeferredDepartureReason.expiredDisconnect) {
        _recovery!.expireDisconnectedPlayer(entry.key);
      } else {
        _recovery!.forfeitAndLeave(entry.key);
      }
    }
    return _recovery;
  }

  /// Explicit, authenticated Forfeit & Leave. Never ordinary Color Up.
  void forfeitAndLeave(String playerId) {
    final recovery = _syncRecovery();
    if (recovery == null) {
      throw StateError('No settlement requiring recovery');
    }
    recovery.forfeitAndLeave(playerId);
    departures.schedule(playerId, DeferredDepartureReason.forfeitAndLeave);
    revisions.advance();
  }

  /// Commits only a fully funded, approved plan.
  bool settleIfApproved() {
    final recovery = _syncRecovery();
    if (recovery == null || !recovery.canCommit) return false;
    recovery.commit();
    session.observeRoundStatus();
    revisions.advance();
    return true;
  }

  /// Close and remove players only once every wager is settled.
  Map<String, int>? finishIfReady() {
    if (_closedRound || session.phase != SessionPhase.roundSettled) return null;
    final shares = cleanup.finish();
    _closedRound = true;
    return shares;
  }
}
