import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:danjays_blackjack_app/widgets/table_corner_stage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('reclaimed top space lifts seating without changing crescent size', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      TableCornerStage(
        seating: CrescentSeating(player: CasinoSeat(
          label: 'Player', kind: 'You', child: Text('Waiting to deal')),
          aiPresent: false),
        controls: Text('Actions'),
      ))));
    final stage = find.byKey(const ValueKey('table-corner-stage'));
    final seats = find.byKey(const ValueKey('casino-seats'));
    expect(tester.getSize(stage).height, 500 - TableCornerStage.recoveredTopSpace);
    expect(tester.getSize(seats).height, 500);
    expect(tester.getTopLeft(seats).dy,
      tester.getTopLeft(stage).dy - TableCornerStage.recoveredTopSpace);
    expect(find.text('Actions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
