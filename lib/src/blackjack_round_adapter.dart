import 'command_executor.dart';
import 'command_state.dart';
import 'round.dart';
import 'rules.dart';

/// Bridges the rules-only round to the validated command pipeline.
/// Construct after BlackjackRound.start().
class BlackjackRoundAdapter implements RoundActionPort {
  final BlackjackRound round;
  BlackjackRoundAdapter(this.round);

  @override
  TablePhase get phase => switch (round.phase) {
        RoundPhase.notStarted => TablePhase.betting,
        RoundPhase.insuranceDecision => TablePhase.insuranceDecision,
        RoundPhase.playerTurns => TablePhase.playerTurns,
        RoundPhase.dealerTurn => TablePhase.dealerTurn,
        RoundPhase.finished => TablePhase.finished,
      };

  @override
  String? get activePlayerId => round.activeSeat?.seatId;

  @override
  Map<String, Set<PlayerMove>> get legalMoves {
    final seatId = activePlayerId;
    if (seatId == null) return {};
    return {seatId: round.allowedActions.map(_toMove).toSet()};
  }

  @override
  void apply(String playerId, PlayerMove move) {
    round.act(playerId, _toAction(move));
  }

  static PlayerAction _toAction(PlayerMove move) => switch (move) {
        PlayerMove.hit => PlayerAction.hit,
        PlayerMove.stand => PlayerAction.stand,
        PlayerMove.doubleDown => PlayerAction.doubleDown,
        PlayerMove.split => PlayerAction.split,
        PlayerMove.surrender => PlayerAction.surrender,
      };

  static PlayerMove _toMove(PlayerAction action) => switch (action) {
        PlayerAction.hit => PlayerMove.hit,
        PlayerAction.stand => PlayerMove.stand,
        PlayerAction.doubleDown => PlayerMove.doubleDown,
        PlayerAction.split => PlayerMove.split,
        PlayerAction.surrender => PlayerMove.surrender,
      };
}
