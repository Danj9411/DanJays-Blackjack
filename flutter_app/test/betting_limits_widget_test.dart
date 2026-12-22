import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('table limits and bankroll stay above dealer', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.text('TABLE MIN \$1.25'), findsOneWidget);
    expect(find.text('TABLE MAX NO LIMIT'), findsOneWidget);
    expect(find.text('Your Bankroll: \$997.50'), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-1')), findsOneWidget);
    expect(find.text('Smallest chip: \$0.25'), findsNothing);
    expect(find.textContaining('Shared Pot:'), findsNothing);
    expect(find.textContaining('Maximum affordable wager:'), findsNothing);

    final minY = tester.getTopLeft(find.text('TABLE MIN \$1.25')).dy;
    final dealerY = tester.getTopLeft(find.text('Dealer')).dy;
    final playerY = tester.getTopLeft(find.text('Player')).dy;
    final bankrollY = tester.getTopLeft(find.text('Your Bankroll: \$997.50')).dy;
    expect(minY, lessThan(dealerY));
    expect(bankrollY, lessThan(dealerY));
    expect(bankrollY, lessThan(playerY));
  });
}
