import 'package:danjays_blackjack_app/widgets/chip_bet_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chip controls add, clear and repeat', (tester) async {
    var added = 0;
    var cleared = 0;
    var repeated = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ChipBetSelector(
      smallestChipUnits: 2,
      onChipSelected: (units) => added += units,
      onClear: () => cleared++,
      onRepeat: () => repeated++,
    ))));
    expect(find.text('\$0.50'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chip-2')));
    await tester.tap(find.text('Clear Bet'));
    await tester.tap(find.text('Repeat Bet'));
    expect(added, 2);
    expect(cleared, 1);
    expect(repeated, 1);
  });
}
