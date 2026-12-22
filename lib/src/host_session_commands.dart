import 'blackjack_session.dart';
import 'host_command_gateway.dart';
import 'host_revision.dart';
import 'insurance_settlement.dart';
import 'player_session.dart';
import 'rules.dart';
import 'table_projection.dart';

enum SessionCommandKind {
  submitBet, withdrawBet, submitSideBet, withdrawSideBet,
  ready, unready, action, insurance,
}

class SessionCommandRequest {
  final String commandId;
  final int expectedRevision;
  final SessionCommandKind kind;
  final int? units;
  final PlayerAction? action;
  final InsuranceChoice? insurance;
  const SessionCommandRequest({
    required this.commandId, required this.expectedRevision,
    required this.kind, this.units, this.action, this.insurance,
  });
}

class SessionCommandReceipt {
  final String commandId;
  final int revision;
  final TableView view;
  const SessionCommandReceipt(this.commandId, this.revision, this.view);
}

class _AcceptedSessionCommand {
  final SessionCommandRequest request;
  final int revision;
  const _AcceptedSessionCommand(this.request, this.revision);
}

/// The host must authenticate the seat and use one shared HostRevision with
/// its coordinator. Direct session mutation outside these boundaries is not
/// revision-tracked. This remains an in-memory, single-host implementation.
class HostSessionCommands {
  final BlackjackSession session;
  final HostRevision revisions;
  final Map<String, _AcceptedSessionCommand> _accepted = {};

  HostSessionCommands(this.session, {HostRevision? revisions})
      : revisions = revisions ?? HostRevision();

  int get revision => revisions.value;

  SessionCommandReceipt submit(HostSeatBinding seat, SessionCommandRequest request) {
    if (request.commandId.isEmpty) throw StateError('Command ID is required');
    final player = PlayerSession(session, seat.playerId);
    final key = '${seat.playerId.length}:${seat.playerId}:${request.commandId}';
    final previous = _accepted[key];
    if (previous != null) {
      final original = previous.request;
      if (original.expectedRevision != request.expectedRevision ||
          original.kind != request.kind || original.units != request.units ||
          original.action != request.action || original.insurance != request.insurance) {
        throw StateError('Command ID reused with different payload');
      }
      return SessionCommandReceipt(request.commandId, previous.revision, player.view);
    }
    if (request.expectedRevision != revision) {
      throw StateError('Stale state revision');
    }
    switch (request.kind) {
      case SessionCommandKind.submitBet:
        if (request.units == null) throw ArgumentError('Bet units required');
        player.submitBet(request.units!);
      case SessionCommandKind.withdrawBet:
        player.withdrawBet();
      case SessionCommandKind.submitSideBet:
        if (request.units == null) throw ArgumentError('Side bet units required');
        player.submitSideBet(request.units!);
      case SessionCommandKind.withdrawSideBet:
        player.withdrawSideBet();
      case SessionCommandKind.ready:
        player.markReady();
      case SessionCommandKind.unready:
        player.unready();
      case SessionCommandKind.action:
        if (request.action == null) throw ArgumentError('Action required');
        player.act(request.action!);
      case SessionCommandKind.insurance:
        if (request.insurance == null) throw ArgumentError('Insurance choice required');
        player.chooseInsurance(request.insurance!);
    }
    final acceptedRevision = revisions.advance();
    _accepted[key] = _AcceptedSessionCommand(request, acceptedRevision);
    return SessionCommandReceipt(request.commandId, acceptedRevision, player.view);
  }
}
