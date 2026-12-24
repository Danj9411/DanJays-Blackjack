import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('host adds a real AI through an empty seat menu', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final target = find.byKey(const ValueKey('empty-seat-action-5'));
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('Add AI Here'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-ai-here')));
    await tester.pumpAndSettle();
    expect(game.aiSeatPositions['bot2'], 5);
    expect(game.session.bettingPlayers, contains('bot2'));
    expect(find.byKey(const ValueKey('empty-seat-action-5')), findsNothing);
    expect(find.text('AI player'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
