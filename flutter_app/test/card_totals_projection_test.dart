import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('player total is backend calculated and dealer final total is hidden', () {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    final view = game.playerView;
    final hands = view.seats.singleWhere((s) => s.playerId == LocalGameSession.playerId).hands;
    expect(hands, isNotEmpty);
    for (final hand in hands) {
      expect(hand.total, isNotNull);
      expect(hand.total, greaterThan(0));
    }
    if (view.phase != SessionPhase.roundSettled) {
      expect(view.dealerFinalTotal, isNull);
    }
  });
}
