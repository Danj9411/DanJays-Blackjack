/// UI- and network-independent command/state boundary.
/// This scaffold does not replace the existing blackjack round engine.
enum TablePhase { betting, insuranceDecision, playerTurns, dealerTurn, settlement, finished }

enum PlayerMove { hit, stand, doubleDown, split, surrender }

class GameSnapshot {
  final int revision;
  final TablePhase phase;
  final String? activePlayerId;
  final Map<String, Set<PlayerMove>> legalMoves;

  GameSnapshot({
    required this.revision,
    required this.phase,
    required this.activePlayerId,
    required Map<String, Set<PlayerMove>> legalMoves,
  }) : legalMoves = Map.unmodifiable(legalMoves.map(
          (key, value) => MapEntry(key, Set<PlayerMove>.unmodifiable(value)),
        ));

  GameSnapshot copyWith({
    int? revision,
    TablePhase? phase,
    String? activePlayerId,
    bool clearActivePlayer = false,
    Map<String, Set<PlayerMove>>? legalMoves,
  }) =>
      GameSnapshot(
        revision: revision ?? this.revision,
        phase: phase ?? this.phase,
        activePlayerId:
            clearActivePlayer ? null : (activePlayerId ?? this.activePlayerId),
        legalMoves: legalMoves ?? this.legalMoves,
      );
}

class PlayerCommand {
  final String playerId;
  final PlayerMove move;
  final int expectedRevision;
  const PlayerCommand(
      {required this.playerId,
      required this.move,
      required this.expectedRevision});
}

class CommandRejection implements Exception {
  final String reason;
  const CommandRejection(this.reason);
  @override
  String toString() => 'CommandRejection: $reason';
}

class CommandAccepted {
  final String playerId;
  final PlayerMove move;
  final int revision;
  const CommandAccepted(this.playerId, this.move, this.revision);
}

class CommandResult {
  final GameSnapshot state;
  final CommandAccepted event;
  const CommandResult(this.state, this.event);
}

/// Validates command routing only. The blackjack engine must still validate
/// hand-specific conditions and perform the card/hand state transition.
class CommandGate {
  static CommandResult accept(GameSnapshot state, PlayerCommand command) {
    if (command.expectedRevision != state.revision) {
      throw const CommandRejection('Stale state revision');
    }
    if (state.phase != TablePhase.playerTurns) {
      throw const CommandRejection('Not accepting player moves in this phase');
    }
    if (state.activePlayerId != command.playerId) {
      throw const CommandRejection('Not this player\'s turn');
    }
    if (!(state.legalMoves[command.playerId]?.contains(command.move) ??
        false)) {
      throw const CommandRejection('Move is not currently legal');
    }
    final next = state.copyWith(revision: state.revision + 1);
    return CommandResult(
        next, CommandAccepted(command.playerId, command.move, next.revision));
  }
}
