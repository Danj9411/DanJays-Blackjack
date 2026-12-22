import 'package:danjays_blackjack_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome screen shows title and engine connection', (tester) async {
    await tester.pumpWidget(const DanJaysBlackjackApp());
    expect(find.text("DanJay's Blackjack"), findsOneWidget);
    expect(find.textContaining('Engine connected:'), findsOneWidget);
    expect(find.text('Play Blackjack'), findsOneWidget);
  });

  testWidgets('play button opens main menu', (tester) async {
    await tester.pumpWidget(const DanJaysBlackjackApp());
    await tester.tap(find.widgetWithText(FilledButton, 'Play Blackjack'));
    await tester.pumpAndSettle();
    expect(find.text('Main Menu'), findsOneWidget);
    expect(find.text('Local Game'), findsOneWidget);
    expect(find.text('Multiplayer'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('local game shows backend balances and betting controls', (tester) async {
    await tester.pumpWidget(const DanJaysBlackjackApp());
    await tester.tap(find.widgetWithText(FilledButton, 'Play Blackjack'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Local Game'));
    await tester.pumpAndSettle();
    expect(find.text('Local Blackjack Table'), findsOneWidget);
    expect(find.text('TABLE MIN \$1.25'), findsOneWidget);
    expect(find.text('TABLE MAX NO LIMIT'), findsOneWidget);
    expect(find.text('Your Bankroll: \$997.50'), findsOneWidget);
    expect(find.textContaining('Shared Pot:'), findsNothing);
    expect(find.textContaining('Maximum affordable wager:'), findsNothing);
    expect(find.text('No cards dealt'), findsNWidgets(2));
    expect(find.text('Current Bet: \$0.00'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Place Bet & Deal'), findsOneWidget);
  });

  testWidgets('placing a chip wager displays real dealt cards', (tester) async {
    await tester.pumpWidget(const DanJaysBlackjackApp());
    await tester.tap(find.widgetWithText(FilledButton, 'Play Blackjack'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Local Game'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('chip-4')));
    await tester.tap(find.byKey(const ValueKey('chip-4')));
    await tester.pump();
    expect(find.text('Current Bet: \$1.25'), findsOneWidget);
    await tester.ensureVisible(find.text('Place Bet & Deal'));
    await tester.tap(find.text('Place Bet & Deal'));
    await tester.pump();
    expect(find.text('Place Bet & Deal'), findsNothing);
    expect(find.text('No cards dealt'), findsNothing);
    expect(find.text('Finish settlement before leaving the table.'), findsNothing);
    expect(find.byType(PopScope), findsOneWidget);
    expect(tester.widget<PopScope<dynamic>>(find.byType(PopScope)).canPop, isFalse);
  });

  testWidgets('back button returns to welcome screen', (tester) async {
    await tester.pumpWidget(const DanJaysBlackjackApp());
    await tester.tap(find.widgetWithText(FilledButton, 'Play Blackjack'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Play Blackjack'), findsOneWidget);
    expect(find.text('Main Menu'), findsNothing);
  });

  testWidgets('welcome screen fits a landscape phone viewport', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DanJaysBlackjackApp());
    expect(find.text("DanJay's Blackjack"), findsOneWidget);
    expect(find.text('Play Blackjack'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small landscape window remains usable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DanJaysBlackjackApp());
    expect(find.text("DanJay's Blackjack"), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.ensureVisible(find.text('Play Blackjack'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop window keeps welcome actions available', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DanJaysBlackjackApp());
    expect(find.text("DanJay's Blackjack"), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Play Blackjack'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
