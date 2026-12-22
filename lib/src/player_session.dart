import 'blackjack_session.dart';
import 'insurance_settlement.dart';
import 'rules.dart';
import 'session_events.dart';
import 'table_projection.dart';

/// A player-bound facade for trusted hosts and future transports.
/// The host MUST authenticate the caller before constructing this object.
/// This is not a network endpoint, token validator, or persistence mechanism.
class PlayerSession {
  final BlackjackSession session;
  final String playerId;

  PlayerSession(this.session, this.playerId) {
    if (!session.pool.members.any((member) => member.id == playerId)) {
      throw ArgumentError.value(playerId, 'playerId', 'Unknown pool member');
    }
  }

  /// Recreate this facade after reconnecting to an existing in-memory session.
  /// The caller supplies its last received event sequence to obtain a delta.
  PlayerSnapshot reconnect({int afterSequence = 0}) => PlayerSnapshot(
        TableProjection.forPlayer(session, playerId),
        session.eventsAfter(afterSequence),
      );

  TableView get view => TableProjection.forPlayer(session, playerId);

  void submitBet(int units) => session.submitBet(playerId, units);
  void withdrawBet() => session.withdrawBet(playerId);
  void submitSideBet(int units) => session.submitSideBet(playerId, units);
  void withdrawSideBet() => session.withdrawSideBet(playerId);
  void markReady() => session.markReady(playerId);
  void unready() => session.unready(playerId);
  void act(PlayerAction action) => session.act(playerId, action);
  void chooseInsurance(InsuranceChoice choice) =>
      session.chooseInsurance(playerId, choice);
}

class PlayerSnapshot {
  final TableView view;
  final List<SessionEvent> missedEvents;
  const PlayerSnapshot(this.view, this.missedEvents);
}
