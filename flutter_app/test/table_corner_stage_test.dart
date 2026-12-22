import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:danjays_blackjack_app/widgets/table_corner_stage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('corner controls stay inside the desktop stage', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TableCornerStage(
      seating: CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You'),
        aiPresent: true),
      controls: Row(children: [Text('Chips'), Spacer(), Text('Deal')]),
    ))));
    final stage = find.byKey(const ValueKey('table-corner-stage'));
    final dock = find.byKey(const ValueKey('protected-control-region'));
    expect(stage, findsOneWidget);
    expect(dock, findsOneWidget);
    expect(tester.getCenter(find.text('Chips')).dx,
      lessThan(tester.getCenter(find.text('Deal')).dx));
    expect(tester.getBottomRight(dock).dy,
      lessThanOrEqualTo(tester.getBottomRight(stage).dy + 1));
    expect(tester.takeException(), isNull);
  });
}
