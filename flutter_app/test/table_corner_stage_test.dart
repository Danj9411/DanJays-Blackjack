import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:danjays_blackjack_app/widgets/table_corner_stage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('corner controls align vertically with the lowest seat', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TableCornerStage(
      seating: CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You'),
        aiPresent: true),
      controls: Row(children: [Text('Chips'), Spacer(), Text('Deal')]),
    ))));
    final stage = find.byKey(const ValueKey('table-corner-stage'));
    final dock = find.byKey(const ValueKey('protected-control-region'));
    final lowestSeat = find.byKey(const ValueKey('crescent-position-4'));
    expect(stage, findsOneWidget);
    expect(dock, findsOneWidget);
    expect(lowestSeat, findsOneWidget);
    expect(tester.getCenter(find.text('Chips')).dx,
      lessThan(tester.getCenter(find.text('Deal')).dx));
    final seatBottom = tester.getBottomRight(lowestSeat).dy;
    final controlsBottom = tester.getBottomRight(dock).dy;
    expect((seatBottom - controlsBottom).abs(), lessThan(30));
    expect(controlsBottom, lessThan(tester.getBottomRight(stage).dy - 100));
    expect(tester.takeException(), isNull);
  });
}
