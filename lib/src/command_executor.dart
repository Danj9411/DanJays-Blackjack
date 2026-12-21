import 'command_state.dart';

/// The existing blackjack round engine is adapted to this interface.
/// Implementations must validate hand-specific rules before mutating a round.
abstract class RoundActionPort {
  /// Apply a command to the real round. Throw on failure; no partial mutation.
  void apply(String playerId, PlayerMove move);

  /// Return a fresh authoritative view after an accepted action.
  TablePhase get phase;
  String? get activePlayerId;
  Map<String, Set<PlayerMove>> get legalMoves;
}

/// A successful command is applied to the round before publishing its revision.
/// A rejected command never advances the published revision.
class CommandExecutor {
  final RoundActionPort round;
  GameSnapshot _state;

  CommandExecutor({required this.round, int initialRevision = 0})
      : _state = GameSnapshot(
          revision: initialRevision,
          phase: round.phase,
          activePlayerId: round.activePlayerId,
          legalMoves: round.legalMoves,
        );

  GameSnapshot get state => _state;

  CommandResult execute(PlayerCommand command) {
    // First validate phase, turn, move, and revision against our snapshot.
    CommandGate.accept(_state, command);

    // Only the host calls this; the round port must be transactional.
    round.apply(command.playerId, command.move);

    // Publish the new revision and freshly calculated legal actions.
    final next = GameSnapshot(
      revision: _state.revision + 1,
      phase: round.phase,
      activePlayerId: round.activePlayerId,
      legalMoves: round.legalMoves,
    );
    _state = next;
    return CommandResult(
      next,
      CommandAccepted(command.playerId, command.move, next.revision),
    );
  }
}
