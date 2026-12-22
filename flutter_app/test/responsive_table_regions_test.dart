import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('compact windows retain reachable controls and seating', (tester) async {
    await tester.binding.setSurfaceSize(const Size(910, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('casino-seats')), findsOneWidget);
    expect(find.byKey(const ValueKey('protected-control-region')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-1')), findsOneWidget);
    expect(find.text('Place Bet & Deal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide desktop controls occupy the lower crescent corners', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('casino-seats'));
    final dock = find.byKey(const ValueKey('protected-control-region'));
    final chip = find.byKey(const ValueKey('chip-1'));
    final deal = find.text('Place Bet & Deal');
    expect(seats, findsOneWidget);
    expect(dock, findsOneWidget);
    expect(tester.getSize(seats).height, greaterThan(500));
    expect(tester.getCenter(chip).dx, lessThan(tester.getCenter(deal).dx));
    expect(tester.getTopLeft(dock).dy, greaterThan(tester.getTopLeft(seats).dy));
    expect(tester.getBottomRight(dock).dy,
      lessThanOrEqualTo(tester.getBottomRight(seats).dy + 1));
    expect(tester.takeException(), isNull);
  });
}
