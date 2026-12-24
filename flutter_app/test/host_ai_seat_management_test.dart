import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('taking AI seat swaps positions without changing identities or money', () {
    final game = LocalGameSession.create();
    final id = LocalGameSession.aiId;
    final name = game.aiNames[id];
    final personality = game.aiPersonalities[id];
    final membersBefore = {for (final m in game.session.pool.members) m.id: m.balanceUnits};
    final potBefore = game.session.pool.potUnits;
    final participantsBefore = List<String>.of(game.participants);
    game.swapAiWithLocalSeat(id, localSeatPosition: 4, targetSeatPosition: 3);
    expect(game.aiSeatPositions[id], 4);
    expect(game.aiNames[id], name);
    expect(game.aiPersonalities[id], personality);
    expect(game.participants, participantsBefore);
    expect(game.session.pool.potUnits, potBefore);
    expect({for (final m in game.session.pool.members) m.id: m.balanceUnits}, membersBefore);
  });

  test('AI swap rejects invalid seats and active betting without mutation', () {
    final game = LocalGameSession.create();
    final id = LocalGameSession.aiId;
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 3, targetSeatPosition: 3), throwsArgumentError);
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 4, targetSeatPosition: 5), throwsArgumentError);
    expect(game.aiSeatPositions[id], 3);
    game.session.submitBet(LocalGameSession.playerId, game.minimumBetUnits);
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 4, targetSeatPosition: 3), throwsStateError);
    expect(game.aiSeatPositions[id], 3);
  });

  test('host can remove AI before betting without changing own bankroll', () {
    final game = LocalGameSession.create();
    final before = game.session.pool.members
        .singleWhere((member) => member.id == LocalGameSession.playerId)
        .balanceUnits;
    expect(game.canManageSeats, isTrue);
    game.removeAi(LocalGameSession.aiId);
    expect(game.aiSeatPositions, isEmpty);
    expect(game.participants, [LocalGameSession.playerId]);
    expect(game.session.bettingPlayers, [LocalGameSession.playerId]);
    expect(game.session.pool.members.length, 1);
    expect(game.session.pool.members.single.balanceUnits, before);
  });

  test('AI removal is rejected after betting starts and does not mutate seats', () {
    final game = LocalGameSession.create();
    game.session.submitBet(LocalGameSession.playerId, game.minimumBetUnits);
    expect(game.canManageSeats, isFalse);
    expect(() => game.removeAi(LocalGameSession.aiId), throwsStateError);
    expect(game.aiSeatPositions[LocalGameSession.aiId], 3);
    expect(game.participants, contains(LocalGameSession.aiId));
  });

  test('AI removal cannot interrupt an active hand', () {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    expect(game.canManageSeats, isFalse);
    expect(() => game.removeAi(LocalGameSession.aiId), throwsStateError);
    expect(game.session.pool.members.length, 2);
  });

  test('removing and adding AI uses a fresh identity and keeps seat free', () {
    final game = LocalGameSession.create();
    game.removeAi(LocalGameSession.aiId);
    final newId = game.addAiAtSeat(3, localSeatPosition: 4);
    expect(newId, isNot(LocalGameSession.aiId));
    expect(game.aiSeatPositions[newId], 3);
    expect(game.participants, [LocalGameSession.playerId, newId]);
  });

  test('unknown or human participant cannot be removed as AI', () {
    final game = LocalGameSession.create();
    expect(() => game.removeAi(LocalGameSession.playerId), throwsArgumentError);
    expect(() => game.removeAi('missing'), throwsArgumentError);
    expect(game.participants.length, 2);
  });
}
