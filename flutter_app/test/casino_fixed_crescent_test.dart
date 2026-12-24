import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seven seats keep fixed anchors with tall hand content', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CrescentSeating(
      aiPresent: false,
      player: const SizedBox.shrink(),
      assignments: [
        for (var position = 1; position <= 7; position++)
          SeatAssignment(position: position,
            occupant: CasinoSeat(label: 'Seat $position', kind: 'AI player',
              width: 240,
              child: SizedBox(height: position == 3 ? 360 : 90,
                child: const Text('Cards')))),
      ],
    ))));
    final third = find.byKey(const ValueKey('crescent-position-3'));
    final fourth = find.byKey(const ValueKey('crescent-position-4'));
    expect(third, findsOneWidget);
    expect(fourth, findsOneWidget);
    expect(tester.getTopLeft(third).dy, lessThan(tester.getTopLeft(fourth).dy));
    expect(find.text('AI player'), findsNWidgets(7));
    expect(tester.takeException(), isNull);
  });
}
