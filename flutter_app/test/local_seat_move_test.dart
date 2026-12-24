import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('host can move into an empty seat before dealing', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final target = find.byKey(const ValueKey('empty-seat-action-5'));
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('Move Here'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('move-here')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('empty-seat-action-5')), findsNothing);
    expect(find.byKey(const ValueKey('empty-seat-action-4')), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('AI player'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
