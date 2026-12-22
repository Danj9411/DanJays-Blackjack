import 'blackjack_session.dart';
import 'host_deferred_departures.dart';
import 'host_revision.dart';
import 'reconnection_grace.dart';

/// Finishes a settled round and removes departing players. Settlement funding
/// must have been completed before this method is called.
class HostRoundCleanup {
  final BlackjackSession session;
  final HostDeferredDepartures departures;
  final ReconnectionGraceTracker grace;
  final HostRevision revisions;
  bool _finished = false;

  HostRoundCleanup(this.session, this.departures, this.grace, this.revisions) {
    if (!identical(session.currentRound, departures.fundedRound)) {
      throw ArgumentError('Departure queue must belong to current round');
    }
  }

  /// Returns pot shares credited to departing players, in quarter units.
  /// Forfeit & Leave always returns zero; its remaining bankroll is instead
  /// transferred to the pot by PoolLedger.deactivateAfterSettlement.
  Map<String, int> finish() {
    if (_finished || session.phase != SessionPhase.roundSettled ||
        !identical(session.currentRound, departures.fundedRound)) {
      throw StateError('Round is not ready for cleanup');
    }
    session.completeRound();
    revisions.advance();
    final shares = departures.applyAfterRound();
    for (final playerId in departures.pending.keys) {
      grace.clear(playerId);
      revisions.advance();
    }
    _finished = true;
    return shares;
  }
}
