import 'blackjack_session.dart';
import 'host_deferred_departures.dart';
import 'host_revision.dart';
import 'reconnection_grace.dart';

/// Finishes a settled round and removes expired disconnected players.
/// Does not resolve unpaid settlements or authorize Forfeit & Leave.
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

  /// Returns pot shares credited to departing players in quarter units.
  /// This is a single-use host operation. It must never bypass settlement.
  Map<String, int> finish() {
    if (_finished || session.phase != SessionPhase.roundSettled ||
        !identical(session.currentRound, departures.fundedRound)) {
      throw StateError('Round is not ready for cleanup');
    }
    // Forfeit & Leave requires a separate verified forfeiture of any
    // post-payout bankroll before the seat can be removed. Never silently
    // retain forfeited funds or use ordinary Color Up for this operation.
    if (departures.pending.values.contains(DeferredDepartureReason.forfeitAndLeave)) {
      throw StateError('Forfeit & Leave final transfer is not yet supported');
    }
    // Finish the game round first; membership changes are safe only after
    // the wager ledger has closed.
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
