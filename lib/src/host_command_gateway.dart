import 'command_executor.dart';
import 'command_state.dart';

/// A host-created seat binding. Never construct one from an unverified client
/// player ID. Authentication and transport remain the host's responsibility.
class HostSeatBinding {
  final String playerId;
  HostSeatBinding(this.playerId) {
    if (playerId.isEmpty) throw ArgumentError.value(playerId, 'playerId');
  }
}

/// Client-controlled fields deliberately contain no player ID.
class HostMoveRequest {
  final String commandId;
  final int expectedRevision;
  final PlayerMove move;
  const HostMoveRequest({
    required this.commandId,
    required this.expectedRevision,
    required this.move,
  });
}

/// Only public acknowledgement data; never exposes the round port or ledger.
class HostMoveReceipt {
  final String commandId;
  final int revision;
  final PlayerMove move;
  const HostMoveReceipt(this.commandId, this.revision, this.move);
}

class _ProcessedMove {
  final HostMoveRequest request;
  final HostMoveReceipt receipt;
  const _ProcessedMove(this.request, this.receipt);
}

/// In-memory, single-host command boundary for player-turn moves.
/// Replays of successful commands return the original receipt without invoking
/// the engine again. Retain this gateway across reconnects for deduplication.
/// Not a network server, authentication provider, or durable event store.
class HostCommandGateway {
  final CommandExecutor executor;
  final Map<String, _ProcessedMove> _processed = {};

  HostCommandGateway(this.executor);

  HostMoveReceipt submit(HostSeatBinding seat, HostMoveRequest request) {
    if (request.commandId.isEmpty) {
      throw const CommandRejection('Command ID is required');
    }
    final key = '${seat.playerId.length}:${seat.playerId}:${request.commandId}';
    final previous = _processed[key];
    if (previous != null) {
      if (previous.request.expectedRevision != request.expectedRevision ||
          previous.request.move != request.move) {
        throw const CommandRejection('Command ID reused with different payload');
      }
      return previous.receipt;
    }

    // CommandExecutor checks revision, phase, active seat and legal move before
    // applying to the authoritative round port. Failed commands are not cached.
    final result = executor.execute(PlayerCommand(
      playerId: seat.playerId,
      move: request.move,
      expectedRevision: request.expectedRevision,
    ));
    final receipt = HostMoveReceipt(
        request.commandId, result.state.revision, request.move);
    _processed[key] = _ProcessedMove(request, receipt);
    return receipt;
  }
}
