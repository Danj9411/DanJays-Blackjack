import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('unsettled table keeps leave protection without warning clutter', (tester) async {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.text('Finish settlement before leaving the table.'), findsNothing);
    expect(find.byType(PopScope), findsOneWidget);
    expect(tester.widget<PopScope<dynamic>>(find.byType(PopScope)).canPop, game.canLeave);
  });
}
