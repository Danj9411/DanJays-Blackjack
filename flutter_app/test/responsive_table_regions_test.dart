import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('controls cannot overlap occupied seats at compact desktop height', (tester) async {
    await tester.binding.setSurfaceSize(const Size(910, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('table-scroll-region'));
    final dock = find.byKey(const ValueKey('protected-control-region'));
    expect(scroll, findsOneWidget);
    expect(dock, findsOneWidget);
    expect(tester.getBottomRight(scroll).dy,
      lessThanOrEqualTo(tester.getTopLeft(dock).dy));
    expect(find.byKey(const ValueKey('chip-1')), findsOneWidget);
    expect(find.text('Place Bet & Deal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide windows give the crescent a larger stage', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('casino-seats'));
    expect(seats, findsOneWidget);
    expect(tester.getSize(seats).height, greaterThan(500));
    expect(tester.takeException(), isNull);
  });
}
