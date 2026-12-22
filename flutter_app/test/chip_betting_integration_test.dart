import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chip-only wager starts at zero, adds chips, and clears', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Current Bet: \$0.00'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.pump();
    expect(find.text('Current Bet: \$0.25'), findsOneWidget);
    await tester.ensureVisible(find.text('Clear Bet'));
    await tester.tap(find.text('Clear Bet'));
    await tester.pump();
    expect(find.text('Current Bet: \$0.00'), findsOneWidget);
  });

  testWidgets('deal uses selected chips and gold casino button', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.ensureVisible(find.byKey(const ValueKey('chip-4')));
    await tester.tap(find.byKey(const ValueKey('chip-4')));
    await tester.pump();
    expect(find.text('Current Bet: \$1.25'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Place Bet & Deal'), findsOneWidget);
    await tester.ensureVisible(find.text('Place Bet & Deal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Place Bet & Deal'));
    await tester.pump();
    expect(game.playerView.phase, isNot(SessionPhase.betting));
    expect(find.text('Place Bet & Deal'), findsNothing);
  });
}
