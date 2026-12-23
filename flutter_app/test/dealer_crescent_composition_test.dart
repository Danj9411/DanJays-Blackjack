import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dealer and crescent retain stable independent layout', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();

    final seats = find.byKey(const ValueKey('casino-seats'));
    final controls = find.byKey(const ValueKey('protected-control-region'));
    expect(seats, findsOneWidget);
    expect(controls, findsOneWidget);
    expect(tester.getSize(seats).height, greaterThan(500));
    expect(tester.getTopLeft(controls).dy,
        greaterThan(tester.getTopLeft(seats).dy));
    expect(tester.getBottomRight(controls).dy,
        lessThanOrEqualTo(tester.getBottomRight(seats).dy + 1));
    expect(tester.takeException(), isNull);
  });
}
