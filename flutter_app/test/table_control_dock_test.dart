import 'package:danjays_blackjack_app/widgets/table_control_dock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chips appear to left of actions in wide table', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox(
      width: 800, child: TableControlDock(chips: Text('Chips'), actions: Text('Deal')),
    ))));
    expect(tester.getCenter(find.text('Chips')).dx,
      lessThan(tester.getCenter(find.text('Deal')).dx));
    expect(tester.takeException(), isNull);
  });
}
