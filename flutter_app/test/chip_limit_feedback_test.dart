import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chip above table maximum identifies maximum, not bankroll', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    // Default maximum is $6.25. Two $5 chips exceed it.
    await tester.tap(find.text('\$5.00').first);
    await tester.pump();
    await tester.tap(find.text('\$5.00').first);
    await tester.pump();
    expect(find.textContaining('Table maximum is'), findsOneWidget);
    expect(find.textContaining('Not enough bankroll'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bankroll has same 20-point emphasis as current bet', (tester) async {
    final game = LocalGameSession.create(settings: const LocalTableSettings());
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final bankroll = tester.widget<Text>(find.byKey(const ValueKey('player-bankroll')));
    final bet = tester.widget<Text>(find.byKey(const ValueKey('current-bet')));
    expect(bankroll.style?.fontSize, bet.style?.fontSize);
    expect(bankroll.style?.fontWeight, FontWeight.bold);
    expect(tester.takeException(), isNull);
  });
}
