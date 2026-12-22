import 'blackjack_session.dart';
import 'rules.dart';

/// Host-owned, polled turn timer. No asynchronous callbacks or client trust.
/// Call synchronize after every accepted session transition, and poll expire.
/// This intentionally does not implement unvalidated basic strategy.
class SessionDecisionTimer {
  final BlackjackSession session;
  final DateTime Function() clock;
  final Duration decisionTimeout;
  DateTime? _deadline;
  String? _seatId;
  String? _handId;

  SessionDecisionTimer(this.session,
      {this.decisionTimeout = const Duration(seconds: 20),
      DateTime Function()? clock})
      : clock = clock ?? DateTime.now {
    if (decisionTimeout <= Duration.zero) {
      throw ArgumentError.value(decisionTimeout, 'decisionTimeout');
    }
  }

  DateTime? get deadline => _deadline;
  String? get activePlayerId => _seatId;
  String? get activeHandId => _handId;

  /// Keep the same deadline for repeated reads of the same turn.
  /// Reset only when the active hand changes or playerTurns ends.
  void synchronize() {
    if (session.phase != SessionPhase.playerTurns) {
      _clear();
      return;
    }
    final round = session.currentRound!.round;
    final seat = round.activeSeat?.seatId;
    final hand = round.activeHand?.id;
    if (seat == null || hand == null) {
      _clear();
      return;
    }
    if (_seatId != seat || _handId != hand || _deadline == null) {
      _seatId = seat;
      _handId = hand;
      _deadline = clock().add(decisionTimeout);
    }
  }

  /// Returns true only if an expired turn was resolved. Stand is the safe
  /// default; it requires no additional wager and never introduces a draw.
  /// On failure, the deadline remains expired so the host can retry.
  bool expire() {
    synchronize();
    final deadline = _deadline;
    if (deadline == null || clock().isBefore(deadline)) return false;
    final round = session.currentRound!.round;
    if (!round.allowedActions.contains(PlayerAction.stand)) {
      throw StateError('Expired turn has no legal stand action');
    }
    session.act(_seatId!, PlayerAction.stand);
    _clear();
    synchronize();
    return true;
  }

  void _clear() {
    _deadline = null;
    _seatId = null;
    _handId = null;
  }
}
