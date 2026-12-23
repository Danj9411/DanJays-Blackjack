import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/theme/casino_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('table limits and bankroll stay above dealer', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.text('TABLE MIN \$1.25'), findsOneWidget);
    expect(find.text('TABLE MAX \$6.25'), findsOneWidget);
    expect(find.text('Your Bankroll: \$993.75'), findsOneWidget);
    final pot = find.byKey(const ValueKey('debug-pot-balance'));
    final tableCash = find.byKey(const ValueKey('debug-table-cash'));
    expect(tester.widget<Text>(pot).data,
      'POT: ${BlackjackTableScreen.money(game.playerView.potUnits)}');
    expect(tester.widget<Text>(tableCash).data,
      'TABLE CASH: ${BlackjackTableScreen.money(game.debugTableCashUnits)}');
    for (final finder in [pot, tableCash]) {
      final style = tester.widget<Text>(finder).style!;
      expect(style.color, CasinoPalette.classicGreen.accent);
      expect(style.fontSize, 20);
      expect(style.fontWeight, FontWeight.bold);
      expect(tester.getBottomRight(finder).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('table-limits'))).dy));
    }
    expect(tester.getCenter(pot).dx, closeTo(tester.getCenter(
      find.byKey(const ValueKey('financial-debug-row'))).dx, 1));
    expect(find.byKey(const ValueKey('chip-1')), findsOneWidget);
    expect(find.text('Smallest chip: \$0.25'), findsNothing);
    expect(find.textContaining('Shared Pot:'), findsNothing);
    expect(find.textContaining('Maximum affordable wager:'), findsNothing);

    final minY = tester.getTopLeft(find.text('TABLE MIN \$1.25')).dy;
    final dealerY = tester.getTopLeft(find.text('Dealer')).dy;
    final playerY = tester.getTopLeft(find.text('Player')).dy;
    final bankrollY = tester.getTopLeft(find.text('Your Bankroll: \$993.75')).dy;
    expect(minY, lessThan(dealerY));
    expect(bankrollY, lessThan(dealerY));
    expect(bankrollY, lessThan(playerY));
  });

  testWidgets('financial diagnostics wrap on narrow landscape without overlap', (tester) async {
    await tester.binding.setSurfaceSize(const Size(520, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final row = find.byKey(const ValueKey('financial-debug-row'));
    final pot = find.byKey(const ValueKey('debug-pot-balance'));
    final tableCash = find.byKey(const ValueKey('debug-table-cash'));
    final min = find.text('TABLE MIN \$1.25');
    expect(row, findsOneWidget);
    expect(pot, findsOneWidget);
    expect(tableCash, findsOneWidget);
    expect(tester.getCenter(pot).dx, closeTo(tester.getCenter(row).dx, 1));
    expect(tester.getTopLeft(tableCash).dy,
      greaterThanOrEqualTo(tester.getBottomRight(pot).dy));
    expect(tester.getBottomRight(tableCash).dy,
      lessThan(tester.getTopLeft(min).dy));
    expect(find.text('Place Bet & Deal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
