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

  test('selecting a preset restores its betting after a custom override', () {
    final game = LocalGameSession.create();
    final id = LocalGameSession.aiId;
    game.configureAiBetting(id, mainBetMultiplier: 5, placeSideBet: true);
    game.configureAiPersonality(id, AiPersonality.conservative);
    expect(game.aiPersonalities[id], AiPersonality.conservative);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound!.stakes[id], game.minimumBetUnits);
    expect(game.session.submittedSideBets[id], isNull);
  });

  test('changing one AI personality leaves another unchanged', () {
    final game = LocalGameSession.create();
    final other = game.addAiAtSeat(2, localSeatPosition: 4);
    final otherPersonality = game.aiPersonalities[other];
    final otherName = game.aiNames[other];
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.funGuy);
    expect(game.aiPersonalities[other], otherPersonality);
    expect(game.aiNames[other], otherName);
    expect(game.aiSeatPositions[other], 2);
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
