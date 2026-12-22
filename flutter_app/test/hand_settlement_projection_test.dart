import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('main hand net returns follow quarter-unit settlement rules', () {
    expect(TableProjection.netMainResult(20, WagerOutcome.win), 20);
    expect(TableProjection.netMainResult(20, WagerOutcome.loss), -20);
    expect(TableProjection.netMainResult(20, WagerOutcome.push), 0);
    expect(TableProjection.netMainResult(20, WagerOutcome.blackjack), 30);
    expect(TableProjection.netMainResult(20, WagerOutcome.surrender), -10);
    expect(TableProjection.netMainResult(20, WagerOutcome.evenMoney), 20);
  });

  test('a dealt hand has a wager but no premature result', () {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    final view = game.playerView;
    final hands = view.seats.singleWhere((s) => s.playerId == LocalGameSession.playerId).hands;
    expect(hands, isNotEmpty);
    expect(hands.first.wagerUnits, game.minimumBetUnits);
    if (view.phase != SessionPhase.roundSettled || view.hiddenDealerCardCount > 0) {
      for (final hand in hands) {
        expect(hand.settledOutcome, isNull);
        expect(hand.netResultUnits, isNull);
      }
    }
  });
}
