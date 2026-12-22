import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chip adds to the current wager and clear resets it', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).controller!.text, '1.25');
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '1.50');
    await tester.tap(find.text('Clear Bet'));
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '0.00');
  });
}
