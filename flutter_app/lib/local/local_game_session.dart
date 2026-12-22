import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Local setup using the existing Dart engine. Wagers and dealing are not
/// automatic: the next step will add player betting controls before readiness.
class LocalGameSession {
  LocalGameSession._(this.session);

  static const playerId = 'you';
  static const aiId = 'bot1';

  final BlackjackSession session;

  factory LocalGameSession.create() {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join(playerId, isHuman: true, balanceUnits: 4000);
    pool.join(aiId, isHuman: false, balanceUnits: 4000);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(const [playerId, aiId]);
    return LocalGameSession._(session);
  }

  TableView get playerView => TableProjection.forPlayer(session, playerId);
}
