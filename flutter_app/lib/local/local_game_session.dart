import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Temporary local setup matching the existing interactive playtest defaults.
/// Betting, AI actions and game setup controls will be added separately.
class LocalGameSession {
  LocalGameSession._(this.session);

  static const playerId = 'you';
  static const aiId = 'bot1';

  final BlackjackSession session;

  factory LocalGameSession.create() {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join(playerId, isHuman: true, balanceUnits: 4000);
    pool.join(aiId, isHuman: false, balanceUnits: 4000);
    return LocalGameSession._(BlackjackSession(pool, Shoe(4)));
  }

  TableView get playerView => TableProjection.forPlayer(session, playerId);
}
