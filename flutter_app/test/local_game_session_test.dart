import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local setup opens betting for human and AI without placing wagers', () {
    final game = LocalGameSession.create();
    final view = game.playerView;
    expect(game.session.pool.members.length, 2);
    expect(game.session.pool.members.first.isHuman, isTrue);
    expect(game.session.pool.members.last.isHuman, isFalse);
    expect(view.phase, SessionPhase.betting);
    expect(view.bettingPlayers, [LocalGameSession.playerId, LocalGameSession.aiId]);
    expect(view.viewerMainBetUnits, isNull);
    expect(view.viewerReady, isFalse);
    expect(game.session.submittedBets, isEmpty);
    expect(game.session.currentRound, isNull);
    expect(view.potUnits, 20);
    expect(view.reserveUnits, 20);
    expect(view.viewerBalanceUnits, 3990);
    expect(view.dealerCards, isEmpty);
    expect(view.seats, isEmpty);
    expect(view.hiddenDealerCardCount, 0);
  });
}
