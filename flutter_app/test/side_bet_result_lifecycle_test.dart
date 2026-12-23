import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('side result disappears at main-hand result phase', () {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true,
      sideMinimumBetUnits: 1,
      sideMaximumBetUnits: 5,
    ));
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.basicHero);
    game.betAndDeal(5, sideBetUnits: 1);
    for (var step = 0; step < 30 &&
        game.playerView.phase != SessionPhase.roundSettled; step++) {
      if (game.awaitingHumanInsurance) {
        game.chooseInsurance(InsuranceChoice.none);
      } else if (game.playerView.phase == SessionPhase.settlementPending) {
        game.fundSettlement();
      } else if (game.playerView.availableActions.contains(PlayerAction.stand)) {
        game.act(PlayerAction.stand);
      } else {
        game.advanceBot();
      }
    }
    final view = game.playerView;
    expect(view.phase, SessionPhase.roundSettled);
    expect(view.settledSideBets, isEmpty);
    expect(view.seats.expand((seat) => seat.hands)
        .any((hand) => hand.settledOutcome != null), isTrue);
  });
}
