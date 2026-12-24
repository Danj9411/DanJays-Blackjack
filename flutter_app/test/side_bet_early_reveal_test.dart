import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('side result is available at the deal, independent of main settlement', () {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true,
      sideMinimumBetUnits: 1,
      sideMaximumBetUnits: 5,
    ));
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.basicHero);
    game.betAndDeal(5, sideBetUnits: 1);
    final view = game.playerView;
    final result = view.settledSideBets[LocalGameSession.playerId];
    expect(result, isNotNull);
    expect(result!.stakeUnits, 1);
    // A random opening dealer natural may finish the entire round at once.
    // Otherwise the dealer hole card and main outcomes remain hidden.
    if (view.phase != SessionPhase.roundSettled) {
      expect(view.hiddenDealerCardCount, 1);
      expect(view.seats.expand((seat) => seat.hands)
          .every((hand) => hand.settledOutcome == null), isTrue);
    }
  });

  test('no side bet produces no side outcome', () {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true,
    ));
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.basicHero);
    game.betAndDeal(5);
    expect(game.playerView.settledSideBets, isEmpty);
  });
}
