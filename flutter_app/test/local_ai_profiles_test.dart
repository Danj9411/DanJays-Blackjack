import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AI receives a stable display name distinct from its internal ID', () {
    final game = LocalGameSession.create();
    final name = game.aiNames[LocalGameSession.aiId];
    expect(name, isNotNull);
    expect(name, isNotEmpty);
    expect(name, isNot(LocalGameSession.aiId));
    expect(game.aiNames[LocalGameSession.aiId], name);
  });

  test('AI main bet multiplier is used when the round starts', () {
    final game = LocalGameSession.create();
    game.configureAiBetting(LocalGameSession.aiId,
      mainBetMultiplier: 3, placeSideBet: false);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound!.stakes[LocalGameSession.aiId],
      game.minimumBetUnits * 3);
  });

  test('AI main bet respects host maximum even at five times minimum', () {
    final game = LocalGameSession.create();
    game.configureAiBetting(LocalGameSession.aiId,
      mainBetMultiplier: 5, placeSideBet: false);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound!.stakes[LocalGameSession.aiId],
      lessThanOrEqualTo(game.maximumBetUnits!));
  });

  test('AI betting profile cannot be changed after a wager is submitted', () {
    final game = LocalGameSession.create();
    game.session.submitBet(LocalGameSession.playerId, game.minimumBetUnits);
    expect(() => game.configureAiBetting(LocalGameSession.aiId,
      mainBetMultiplier: 2, placeSideBet: true), throwsStateError);
  });

  test('removing an AI clears its name and betting profile', () {
    final game = LocalGameSession.create();
    game.removeAi(LocalGameSession.aiId);
    expect(game.aiNames.containsKey(LocalGameSession.aiId), isFalse);
    expect(game.aiBettingProfiles.containsKey(LocalGameSession.aiId), isFalse);
  });
}
