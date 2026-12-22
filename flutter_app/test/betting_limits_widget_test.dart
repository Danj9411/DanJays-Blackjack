import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('betting screen distinguishes table limit from affordable wager', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.text('Table minimum: \$1.25'), findsOneWidget);
    expect(find.text('Table maximum: Not configured'), findsOneWidget);
    expect(find.text('Maximum affordable wager: \$997.50'), findsOneWidget);
    expect(find.text('Smallest chip: \$0.25'), findsOneWidget);
  });
}
