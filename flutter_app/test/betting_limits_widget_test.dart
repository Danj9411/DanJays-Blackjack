import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/theme/casino_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('table limits and financial header stay above dealer', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.text('TABLE MIN \$1.25'), findsOneWidget);
    expect(find.text('TABLE MAX \$6.25'), findsOneWidget);
    expect(find.text('Your Bankroll: \$993.75'), findsOneWidget);
    final appBar = find.byType(AppBar);
    final pot = find.byKey(const ValueKey('debug-pot-balance'));
    final tableCash = find.byKey(const ValueKey('debug-table-cash'));
    final bankroll = find.byKey(const ValueKey('player-bankroll'));
    for (final finder in [pot, tableCash, bankroll]) {
      expect(find.descendant(of: appBar, matching: finder), findsOneWidget);
      expect(tester.getCenter(finder).dy,
        closeTo(tester.getCenter(appBar).dy, 1));
    }
    expect(tester.getCenter(pot).dx,
      closeTo(tester.getCenter(appBar).dx, 1));
    expect(tester.getCenter(tableCash).dx,
      greaterThan(tester.getCenter(appBar).dx));
    expect(tester.getCenter(bankroll).dx,
      greaterThan(tester.getCenter(tableCash).dx));
    expect(find.text('Local Blackjack Table'), findsOneWidget);
    expect(find.byKey(const ValueKey('financial-debug-row')), findsNothing);
    expect(find.descendant(
      of: find.byKey(const ValueKey('table-scroll-region')),
      matching: pot), findsNothing);
    expect(find.descendant(
      of: find.byKey(const ValueKey('table-scroll-region')),
      matching: tableCash), findsNothing);
    expect(tester.getSize(appBar).height, kToolbarHeight);
    expect(tester.widget<Text>(pot).data,
      'POT: ${BlackjackTableScreen.money(game.playerView.potUnits)}');
    expect(tester.widget<Text>(tableCash).data,
      'TABLE CASH: ${BlackjackTableScreen.money(game.debugTableCashUnits)}');
    for (final finder in [pot, tableCash, bankroll]) {
      final style = tester.widget<Text>(finder).style!;
      expect(style.color, CasinoPalette.classicGreen.accent);
      expect(style.fontSize, 20);
      expect(style.fontWeight, FontWeight.bold);
    }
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

  testWidgets('financial diagnostics fit narrow landscape AppBar without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(520, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final appBar = find.byType(AppBar);
    final pot = find.byKey(const ValueKey('debug-pot-balance'));
    final tableCash = find.byKey(const ValueKey('debug-table-cash'));
    final bankroll = find.byKey(const ValueKey('player-bankroll'));
    for (final finder in [pot, tableCash, bankroll]) {
      expect(find.descendant(of: appBar, matching: finder), findsOneWidget);
    }
    expect(tester.getSize(appBar).height, kToolbarHeight);
    expect(find.byKey(const ValueKey('financial-debug-row')), findsNothing);
    expect(find.text('Place Bet & Deal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('diagnostics do not increase table body height', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: game.playerView,
      viewerId: LocalGameSession.playerId,
      minimumBetUnits: game.minimumBetUnits,
      maximumBetUnits: game.maximumBetUnits,
    )));
    final limitsY = tester.getTopLeft(
      find.byKey(const ValueKey('table-limits'))).dy;
    final appBarHeight = tester.getSize(find.byType(AppBar)).height;

    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: game.playerView,
      viewerId: LocalGameSession.playerId,
      minimumBetUnits: game.minimumBetUnits,
      maximumBetUnits: game.maximumBetUnits,
      debugTableCashUnits: game.debugTableCashUnits,
    )));
    expect(tester.getTopLeft(find.byKey(const ValueKey('table-limits'))).dy,
      limitsY);
    expect(tester.getSize(find.byType(AppBar)).height, appBarHeight);
  });
}
