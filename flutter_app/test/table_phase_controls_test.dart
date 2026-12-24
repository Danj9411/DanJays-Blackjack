import 'package:danjays_blackjack_app/widgets/table_control_dock.dart';
import 'package:danjays_blackjack_app/widgets/chip_bet_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('betting chips use a square two-column group', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: ChipBetSelector(smallestChipUnits: 1,
        onChipSelected: (_) {}, onClear: () {}, showManagement: false),
    ))));
    final a = tester.getCenter(find.byKey(const ValueKey('chip-1')));
    final b = tester.getCenter(find.byKey(const ValueKey('chip-2')));
    final c = tester.getCenter(find.byKey(const ValueKey('chip-4')));
    expect(a.dy, closeTo(b.dy, 2));
    expect(c.dy, greaterThan(a.dy));
    expect(find.text('Clear Bet'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('action controls can occupy both corners without center overlap', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      TableControlDock(leftActions: Text('Hit'),
        actions: Text('Double Down')))));
    expect(tester.getCenter(find.text('Hit')).dx,
      lessThan(tester.getCenter(find.text('Double Down')).dx));
    expect(tester.takeException(), isNull);
  });
}
