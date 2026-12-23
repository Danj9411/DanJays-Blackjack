import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('player total is visible but final dealer score stays hidden during play', (tester) async {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    final view = game.playerView;
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: view,
      viewerId: LocalGameSession.playerId,
      minimumBetUnits: game.minimumBetUnits,
    )));
    final playerHand = view.seats
        .singleWhere((seat) => seat.playerId == LocalGameSession.playerId)
        .hands
        .first;
    expect(find.text('${playerHand.total}'), findsOneWidget);
    expect(find.textContaining('Total:'), findsNothing);
    if (view.dealerFinalTotal == null) {
      expect(find.byKey(const ValueKey('dealer-final-total')), findsNothing);
    }
  });
}
