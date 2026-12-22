import 'ai_player.dart';
import 'blackjack_session.dart';
import 'host_command_gateway.dart';
import 'host_session_commands.dart';
import 'insurance_settlement.dart';

/// Runs configured bot seats on the hosting player's machine.
/// All changes pass through the same revisioned command path as LAN players.
class LanAiDriver {
  final BlackjackSession session;
  final HostSessionCommands commands;
  final Map<String, AiPlayerController> bots;
  int _sequence = 0;
  Object? _insuranceRound;
  final Set<String> _insuranceDone = {};

  LanAiDriver(this.session, this.commands, Iterable<AiPlayerController> controllers)
      : bots = {for (final bot in controllers) bot.playerId: bot} {
    if (!identical(commands.session, session)) {
      throw ArgumentError('AI commands must belong to this session');
    }
    for (final bot in bots.values) {
      if (!identical(bot.session, session) ||
          !session.pool.members.any((m) => m.id == bot.playerId && !m.isHuman)) {
        throw ArgumentError('AI must control a bot in this session');
      }
    }
    if (bots.length != controllers.length) {
      throw ArgumentError('Duplicate AI seat');
    }
  }

  void _send(String id, SessionCommandKind kind,
      {int? units, dynamic action, InsuranceChoice? insurance}) {
    commands.submit(HostSeatBinding(id), SessionCommandRequest(
      commandId: 'host-ai-${++_sequence}',
      expectedRevision: commands.revision,
      kind: kind,
      units: units,
      action: action,
      insurance: insurance,
    ));
  }

  /// One pass per host tick. Never starts a round or funds a settlement.
  void tick() {
    if (session.phase == SessionPhase.betting) {
      for (final id in session.bettingPlayers) {
        final bot = bots[id];
        if (bot == null || session.readyPlayers.contains(id)) continue;
        if (!session.submittedBets.containsKey(id)) {
          final member = session.pool.members.singleWhere((m) => m.id == id);
          final minimum = session.pool.minimumBetUnits;
          if (member.balanceUnits < minimum) continue;
          final main = bot.bettingProfile.mainWager(minimum, member.balanceUnits);
          _send(id, SessionCommandKind.submitBet, units: main);
          final side = bot.bettingProfile.sideWager(minimum, member.balanceUnits - main);
          if (side != null) _send(id, SessionCommandKind.submitSideBet, units: side);
        }
        _send(id, SessionCommandKind.ready);
      }
    }
    final funded = session.currentRound;
    if (!identical(_insuranceRound, funded)) {
      _insuranceRound = funded;
      _insuranceDone.clear();
    }
    if (funded != null && session.phase == SessionPhase.insuranceDecision) {
      for (final seat in funded.round.seats) {
        final id = seat.seatId;
        if (bots.containsKey(id) && !_insuranceDone.contains(id)) {
          _send(id, SessionCommandKind.insurance, insurance: InsuranceChoice.none);
          _insuranceDone.add(id);
        }
      }
    }
    // Bound work per tick even if a bot repeatedly hits or splits.
    for (var i = 0; i < 32 && session.phase == SessionPhase.playerTurns; i++) {
      final round = session.currentRound!.round;
      final id = round.activeSeat?.seatId;
      if (id == null || !bots.containsKey(id)) break;
      final action = bots[id]!.policy.choose(
          round.activeHand!, round.publicDealerCards.first, round.allowedActions);
      _send(id, SessionCommandKind.action, action: action);
    }
  }
}
