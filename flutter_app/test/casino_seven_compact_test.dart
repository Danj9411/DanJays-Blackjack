import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seven occupied seats use one compact horizontal lane', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(aiPresent: false,
        player: const SizedBox.shrink(),
        assignments: [
          for (var position = 1; position <= 7; position++)
            SeatAssignment(position: position,
              occupant: CasinoSeat(label: 'Seat $position', kind: 'AI player',
                width: 190, child: const SizedBox(height: 180))),
        ]),
    ))));
    expect(find.byKey(const ValueKey('compact-occupied-seats')), findsOneWidget);
    expect(find.text('Empty'), findsNothing);
    expect(tester.getSize(find.byKey(const ValueKey('casino-seats'))).height, 172);
    expect(tester.takeException(), isNull);
  });
}
