import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('table has only one dealer tray and no round phase banner', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BlackjackTableScreen()));
    expect(find.byKey(const ValueKey('dealer-chip-tray')), findsOneWidget);
    expect(find.byKey(const ValueKey('round-phase')), findsNothing);
    expect(find.byKey(const ValueKey('dealer-felt-area')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
