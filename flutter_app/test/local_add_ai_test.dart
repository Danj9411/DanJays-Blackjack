import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adding AI creates a real participant and includes it in dealing', () {
    final game = LocalGameSession.create();
    final id = game.addAiAtSeat(5, localSeatPosition: 4);
    expect(id, 'bot2');
    expect(game.aiSeatPositions[id], 5);
    expect(game.session.bettingPlayers, contains(id));
    expect(game.session.pool.members.any((member) => member.id == id && !member.isHuman), isTrue);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.playerView.seats.any((seat) => seat.playerId == id), isTrue);
    expect(() => game.addAiAtSeat(6, localSeatPosition: 4), throwsStateError);
  });

  test('adding AI respects occupancy and deck restrictions', () {
    final game = LocalGameSession.create();
    expect(() => game.addAiAtSeat(3, localSeatPosition: 4), throwsArgumentError);
    expect(() => game.addAiAtSeat(4, localSeatPosition: 4), throwsArgumentError);
    final oneDeck = LocalGameSession.create(
      settings: const LocalTableSettings(decks: 1));
    expect(() => oneDeck.addAiAtSeat(5, localSeatPosition: 4), throwsStateError);
    expect(oneDeck.session.phase, SessionPhase.betting);
  });
}
