import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('controls stay just below seats rather than overlapping them', (tester) async {
    await tester.binding.setSurfaceSize(const Size(910, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('casino-seats'));
    final dock = find.byKey(const ValueKey('protected-control-region'));
    expect(find.byKey(const ValueKey('table-scroll-region')), findsOneWidget);
    expect(seats, findsOneWidget);
    expect(dock, findsOneWidget);
    final gap = tester.getTopLeft(dock).dy - tester.getBottomRight(seats).dy;
    expect(gap, greaterThanOrEqualTo(0));
    expect(gap, lessThan(30));
    expect(find.byKey(const ValueKey('chip-1')), findsOneWidget);
    expect(find.text('Place Bet & Deal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide windows scale both crescent and control group', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('casino-seats'));
    final controls = find.byKey(const ValueKey('proportional-table-controls'));
    expect(seats, findsOneWidget);
    expect(controls, findsOneWidget);
    expect(tester.getSize(seats).height, greaterThan(500));
    expect(tester.getSize(controls).width, greaterThan(900));
    expect(tester.getTopLeft(controls).dy,
      greaterThanOrEqualTo(tester.getBottomRight(seats).dy));
    expect(tester.takeException(), isNull);
  });
}
