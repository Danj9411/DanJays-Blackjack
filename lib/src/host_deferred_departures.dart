import 'funded_round.dart';

/// Host-owned departure queue. Record decisions during the round, but apply
/// membership changes only after the entire round (not merely side bets)
/// has settled. This does not authenticate connections or poll grace timers.
enum DeferredDepartureReason { expiredDisconnect, forfeitAndLeave }

class HostDeferredDepartures {
  final FundedRound fundedRound;
  final Map<String, DeferredDepartureReason> _pending = {};
  bool _applied = false;

  HostDeferredDepartures(this.fundedRound);

  Map<String, DeferredDepartureReason> get pending => Map.unmodifiable(_pending);
  bool get isApplied => _applied;

  /// The host must call this only for a verified expired grace period or an
  /// authenticated explicit Forfeit & Leave choice.
  void schedule(String playerId, DeferredDepartureReason reason) {
    if (_applied) {
      throw StateError('Departure queue already applied');
    }
    if (!fundedRound.pool.members.any((m) => m.id == playerId && m.isHuman)) {
      throw ArgumentError.value(playerId, 'playerId');
    }
    final previous = _pending[playerId];
    if (previous != null && previous != reason) {
      throw StateError('Conflicting departure reasons');
    }
    _pending[playerId] = reason;
  }

  /// Returns the credited pot shares. An expired disconnect receives a share;
  /// Forfeit & Leave receives none. Never call before main-hand settlement.
  Map<String, int> applyAfterRound() {
    if (_applied) {
      throw StateError('Departures already applied');
    }
    if (!fundedRound.isSettled || fundedRound.pool.isBetting) {
      throw StateError('Entire round must settle before departure');
    }
    final shares = <String, int>{};
    for (final entry in _pending.entries) {
      shares[entry.key] = fundedRound.pool.deactivateAfterSettlement(entry.key,
          forfeitAndLeave: entry.value == DeferredDepartureReason.forfeitAndLeave);
    }
    _applied = true;
    return Map.unmodifiable(shares);
  }
}
