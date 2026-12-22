import 'blackjack_session.dart';
import 'rules.dart';

enum DecisionTimeoutPolicy { stand, surrenderIfLegal }

/// Host-owned, polled turn timer. No asynchronous callbacks or client trust.
/// Route player actions through act(), and poll expire() on the host.
/// No unvalidated basic-strategy decisions or additional wagers are made.
class SessionDecisionTimer {
  final BlackjackSession session;
  final DateTime Function() clock;
  final Duration decisionTimeout;
  final DecisionTimeoutPolicy timeoutPolicy;
  DateTime? _deadline;
  String? _seatId;
  String? _handId;

  SessionDecisionTimer(this.session,
      {this.decisionTimeout = const Duration(seconds: 20),
      this.timeoutPolicy = DecisionTimeoutPolicy.stand,
      DateTime Function()? clock})
      : clock = clock ?? DateTime.now {
    if (decisionTimeout <= Duration.zero) {
      throw ArgumentError.value(decisionTimeout, 'decisionTimeout');
    }
  }

  DateTime? get deadline => _deadline;
  String? get activePlayerId => _seatId;
  String? get activeHandId => _handId;

  /// Repeated reads do not extend a deadline. A new seat/hand gets a fresh one.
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

  /// Validates via the session, then restarts the clock only on success.
  /// A Hit that keeps the same hand active gets a new decision window.
  void act(String playerId, PlayerAction action) {
    synchronize();
    // An expired decision must be resolved by the host before new input.
    if (_deadline != null && !clock().isBefore(_deadline!)) {
      throw StateError('Decision deadline expired');
    }
    session.act(playerId, action);
    _clear();
    synchronize();
  }

  /// Returns true only when an expired turn is resolved successfully.
  /// Surrender is used only if configured and legal, otherwise Stand.
  /// Failed operations retain the expired deadline for safe retry.
  bool expire() {
    synchronize();
    final deadline = _deadline;
    if (deadline == null || clock().isBefore(deadline)) return false;
    final round = session.currentRound!.round;
    final allowed = round.allowedActions;
    final action = timeoutPolicy == DecisionTimeoutPolicy.surrenderIfLegal &&
            allowed.contains(PlayerAction.surrender)
        ? PlayerAction.surrender
        : PlayerAction.stand;
    if (!allowed.contains(action)) {
      throw StateError('Expired turn has no legal fallback action');
    }
    session.act(_seatId!, action);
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
