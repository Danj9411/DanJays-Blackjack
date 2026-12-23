import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local AI has original name and one of six personalities', () {
    final game = LocalGameSession.create();
    expect(originalAiNames, contains(game.aiNames[LocalGameSession.aiId]));
    expect(AiPersonality.values, contains(game.aiPersonalities[LocalGameSession.aiId]));
  });

  test('host can choose conservative personality and AI bets minimum', () {
    final game = LocalGameSession.create();
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.conservative);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound!.stakes[LocalGameSession.aiId],
      game.minimumBetUnits);
  });

  test('personality cannot be changed during an active round', () {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    expect(() => game.configureAiPersonality(LocalGameSession.aiId,
      AiPersonality.chaos), throwsStateError);
  });

  test('removing AI clears personality and its seat', () {
    final game = LocalGameSession.create();
    game.removeAi(LocalGameSession.aiId);
    expect(game.aiPersonalities, isEmpty);
    expect(game.aiSeatPositions, isEmpty);
  });
}
