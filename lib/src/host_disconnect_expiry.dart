import 'host_deferred_departures.dart';
import 'host_revision.dart';
import 'host_settlement_recovery.dart';
import 'reconnection_grace.dart';

/// Host-polled bridge from expired reconnect windows to financial recovery
/// and end-of-round departures. The host must use the SAME grace tracker as
/// its reconnection handler. This class never charges money or removes seats.
class HostDisconnectExpiry {
  final ReconnectionGraceTracker grace;
  final HostDeferredDepartures departures;
  final HostRevision revisions;
  final HostSettlementRecovery? recovery;

  HostDisconnectExpiry(this.grace, this.departures, this.revisions,
      {this.recovery}) {
    if (recovery != null &&
        !identical(recovery!.fundedRound, departures.fundedRound)) {
      throw ArgumentError('Recovery and departures must use the same round');
    }
  }

  /// Returns only newly expired players. Repeated polls never schedule twice.
  List<String> poll() {
    final newlyExpired = <String>[];
    for (final playerId in grace.expiredPlayers()) {
      if (departures.pending.containsKey(playerId)) {
        continue;
      }
      if (!departures.fundedRound.pool.members.any((m) => m.id == playerId)) {
        grace.clear(playerId);
        continue;
      }
      // If a funding request is currently pending, cap the disconnected
      // player's obligation before queuing departure. No debit occurs here.
      if (recovery != null && !recovery!.isCompleted &&
          departures.fundedRound.isSettlementPending) {
        recovery!.expireDisconnectedPlayer(playerId);
      }
      departures.schedule(playerId, DeferredDepartureReason.expiredDisconnect);
      revisions.advance();
      newlyExpired.add(playerId);
    }
    return List.unmodifiable(newlyExpired);
  }
}
