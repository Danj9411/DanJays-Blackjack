import 'package:danjays_blackjack_app/widgets/dealer_chip_tray.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dealer tray is visual only with no pot amount', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: Center(child: DealerChipTray()),
    )));
    expect(find.byKey(const ValueKey('dealer-chip-tray')), findsOneWidget);
    expect(find.textContaining('Shared Pot'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
