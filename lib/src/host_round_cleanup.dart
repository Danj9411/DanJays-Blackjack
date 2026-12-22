import 'blackjack_session.dart';
import 'host_deferred_departures.dart';
import 'host_revision.dart';

/// Finishes a fully paid round, removes players who must leave, then attempts
/// to refill the shared pot for the next round. Never invents money.
class HostRoundCleanupResult {
  final Map<String, int> returnedPotShares;
  final bool hasActivePlayers;
  final bool needsMoreFunds;
  final int replenishmentPerPlayerUnits;
  const HostRoundCleanupResult(this.returnedPotShares, this.hasActivePlayers,
      this.needsMoreFunds, this.replenishmentPerPlayerUnits);
}

class HostRoundCleanup {
  final BlackjackSession session;
  final HostRevision revisions;
  final HostDeferredDepartures departures;
  bool _finished = false;

  HostRoundCleanup(this.session, this.revisions, this.departures) {
    if (!identical(session.currentRound, departures.fundedRound)) {
      throw ArgumentError('Departure queue must belong to current round');
    }
  }

  HostRoundCleanupResult finish() {
    if (_finished || session.phase != SessionPhase.roundSettled ||
        !departures.fundedRound.isSettled || session.pool.isBetting) {
      throw StateError('Round is not ready for cleanup');
    }
    // Validate queued seats before closing the round. Applying departures is
    // permitted only when all wagers are already settled.
    for (final id in departures.pending.keys) {
      if (!session.pool.members.any((m) => m.id == id && m.isHuman)) {
        throw StateError('Queued departure no longer owns a seat');
      }
    }
    session.completeRound();
    final shares = departures.applyAfterRound();
    revisions.advance();
    _finished = true;
    final pool = session.pool;
    if (pool.members.isNotEmpty && pool.needsReplenishment) {
      final each = pool.replenishmentPerMemberUnits;
      if (pool.members.every((m) => m.balanceUnits >= each)) {
        pool.replenish();
        revisions.advance();
      }
    }
    return HostRoundCleanupResult(shares, pool.members.isNotEmpty,
        pool.needsReplenishment, pool.replenishmentPerMemberUnits);
  }
}
