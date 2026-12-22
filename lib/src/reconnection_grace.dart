/// Tracks reconnect eligibility, not identity authentication or seat control.
/// Host must authenticate reconnects before calling reconnect(). No wagers,
/// payouts, turn clocks or player ownership are modified by this tracker.
class ReconnectionGraceTracker {
  final Duration gracePeriod;
  final DateTime Function() clock;
  final Map<String, DateTime> _deadlines = {};

  ReconnectionGraceTracker({
    Duration decisionTimeout = const Duration(seconds: 20),
    Duration? gracePeriod,
    DateTime Function()? clock,
  })  : gracePeriod = gracePeriod ?? decisionTimeout * 2,
        clock = clock ?? DateTime.now {
    if (decisionTimeout <= Duration.zero || this.gracePeriod <= Duration.zero) {
      throw ArgumentError('Timeouts must be positive');
    }
  }

  Map<String, DateTime> get deadlines => Map.unmodifiable(_deadlines);

  /// First disconnect starts the grace window; duplicates cannot extend it.
  DateTime disconnect(String playerId) {
    if (playerId.isEmpty) throw ArgumentError.value(playerId, 'playerId');
    return _deadlines.putIfAbsent(playerId, () => clock().add(gracePeriod));
  }

  bool isWithinGrace(String playerId) {
    final deadline = _deadlines[playerId];
    return deadline != null && clock().isBefore(deadline);
  }

  /// Caller must authenticate the reconnecting player before invoking this.
  /// Expired sessions cannot silently regain ownership.
  bool reconnect(String playerId) {
    if (!isWithinGrace(playerId)) return false;
    _deadlines.remove(playerId);
    return true;
  }

  /// Returns expired player IDs for host policy decisions. Does not remove
  /// participants or change their outstanding financial obligations.
  List<String> expiredPlayers() => List.unmodifiable(_deadlines.entries
      .where((entry) => !clock().isBefore(entry.value))
      .map((entry) => entry.key));

  void clear(String playerId) {
    _deadlines.remove(playerId);
  }
}
