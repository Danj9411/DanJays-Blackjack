import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seats accept human and AI occupants at arbitrary positions', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: CrescentSeating(
      player: SizedBox.shrink(), aiPresent: false,
      assignments: [
        SeatAssignment(position: 1,
          occupant: CasinoSeat(label: 'Seat 1', kind: 'You')),
        SeatAssignment(position: 7,
          occupant: CasinoSeat(label: 'Seat 7', kind: 'AI player')),
      ],
    ))));
    expect(find.text('You'), findsOneWidget);
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact layout prioritizes assigned occupants', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(player: SizedBox.shrink(), aiPresent: false,
        assignments: [
          SeatAssignment(position: 2,
            occupant: CasinoSeat(label: 'Seat 2', kind: 'AI player')),
          SeatAssignment(position: 6,
            occupant: CasinoSeat(label: 'Seat 6', kind: 'You')),
        ]),
    ))));
    expect(find.byKey(const ValueKey('compact-occupied-seats')), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
