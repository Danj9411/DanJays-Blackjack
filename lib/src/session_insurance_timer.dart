import 'blackjack_session.dart';
import 'insurance_settlement.dart';

/// Host-owned insurance timer. Each pending seat has an independent deadline.
/// Expiration declines insurance and even money; it never creates a wager.
/// The host must poll expire() and route decisions through choose().
class SessionInsuranceTimer {
  final BlackjackSession session;
  final Duration insuranceTimeout;
  final DateTime Function() clock;
  final Map<String, DateTime> _deadlines = {};

  SessionInsuranceTimer(this.session,
      {this.insuranceTimeout = const Duration(seconds: 20),
      DateTime Function()? clock})
      : clock = clock ?? DateTime.now {
    if (insuranceTimeout <= Duration.zero) {
      throw ArgumentError.value(insuranceTimeout, 'insuranceTimeout');
    }
  }

  Map<String, DateTime> get deadlines => Map.unmodifiable(_deadlines);

  void synchronize() {
    if (session.phase != SessionPhase.insuranceDecision) {
      _deadlines.clear();
      return;
    }
    final pending = session.currentRound!.pendingInsurancePlayers;
    _deadlines.removeWhere((id, _) => !pending.contains(id));
    for (final id in pending) {
      _deadlines.putIfAbsent(id, () => clock().add(insuranceTimeout));
    }
  }

  void choose(String playerId, InsuranceChoice choice) {
    synchronize();
    final deadline = _deadlines[playerId];
    if (deadline == null || !clock().isBefore(deadline)) {
      throw StateError('Insurance decision unavailable or expired');
    }
    session.chooseInsurance(playerId, choice);
    synchronize();
  }

  /// Resolve every expired pending seat, in session seat order. A failure
  /// leaves the seat pending so a later poll can retry without double payout.
  int expire() {
    synchronize();
    if (session.phase != SessionPhase.insuranceDecision) return 0;
    var resolved = 0;
    final ids = session.currentRound!.round.seats.map((s) => s.seatId).toList();
    for (final id in ids) {
      final deadline = _deadlines[id];
      if (deadline == null || clock().isBefore(deadline)) continue;
      session.chooseInsurance(id, InsuranceChoice.none);
      resolved++;
      synchronize();
    }
    return resolved;
  }
}
