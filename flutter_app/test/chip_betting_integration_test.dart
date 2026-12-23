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

  testWidgets('Place Bet stays disabled until minimum and disables on clear', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    FilledButton deal() => tester.widget<FilledButton>(
      find.byKey(const ValueKey('place-bet-and-deal')));
    expect(deal().onPressed, isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.pump();
    expect(deal().onPressed, isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('chip-4')));
    await tester.tap(find.byKey(const ValueKey('chip-4')));
    await tester.pump();
    expect(deal().onPressed, isNotNull);
    await tester.ensureVisible(find.text('Clear Bet'));
    await tester.tap(find.text('Clear Bet'));
    await tester.pump();
    expect(deal().onPressed, isNull);
    expect(game.playerView.phase, SessionPhase.betting);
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
