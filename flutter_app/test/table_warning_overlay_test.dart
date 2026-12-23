import 'package:danjays_blackjack_app/widgets/table_control_dock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('bet warning does not move chips or confirmation', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Widget dock(bool warning) => MaterialApp(home: Scaffold(body: Center(
      child: SizedBox(width: 900, child: TableControlDock(
        chips: const Text('Add chips', key: ValueKey('chips')),
        actions: const Text('Place Bet & Deal', key: ValueKey('confirm')),
        error: warning ? const Text('Below table minimum') : null,
      )),
    )));
    await tester.pumpWidget(dock(false));
    final chipsBefore = tester.getTopLeft(find.byKey(const ValueKey('chips')));
    final confirmBefore = tester.getTopLeft(find.byKey(const ValueKey('confirm')));
    await tester.pumpWidget(dock(true));
    expect(tester.getTopLeft(find.byKey(const ValueKey('chips'))), chipsBefore);
    expect(tester.getTopLeft(find.byKey(const ValueKey('confirm'))), confirmBefore);
    expect(find.byKey(const ValueKey('table-warning-overlay')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
