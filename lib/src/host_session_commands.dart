import 'blackjack_session.dart';
import 'host_command_gateway.dart';
import 'insurance_settlement.dart';
import 'player_session.dart';
import 'rules.dart';
import 'table_projection.dart';

/// Supported player-owned operations. Administrative settlement, funding and
/// round lifecycle operations are intentionally excluded.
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
    required this.commandId,
    required this.expectedRevision,
    required this.kind,
    this.units,
    this.action,
    this.insurance,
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

/// Host-owned, in-memory command router for BlackjackSession.
/// The host must verify identity before supplying a HostSeatBinding and must
/// route ALL player mutations through this instance to preserve revisions.
/// Do not expose this object or raw session state to network clients.
class HostSessionCommands {
  final BlackjackSession session;
  int _revision = 0;
  final Map<String, _AcceptedSessionCommand> _accepted = {};

  HostSessionCommands(this.session);

  int get revision => _revision;

  SessionCommandReceipt submit(HostSeatBinding seat, SessionCommandRequest request) {
    if (request.commandId.isEmpty) throw StateError('Command ID is required');
    // Validates that the host-bound identity belongs to this session.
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
      // Return a fresh viewer-safe projection, never an old hidden-card view.
      return SessionCommandReceipt(request.commandId, previous.revision, player.view);
    }
    if (request.expectedRevision != _revision) {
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
    _revision++;
    _accepted[key] = _AcceptedSessionCommand(request, _revision);
    return SessionCommandReceipt(request.commandId, _revision, player.view);
  }
}
