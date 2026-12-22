import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('landscape phone prioritizes occupied seats and keeps empties accessible', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(aiPresent: true,
        player: CasinoSeat(label: 'Player', kind: 'You', width: 220)),
    ))));
    expect(find.byKey(const ValueKey('compact-occupied-seats')), findsOneWidget);
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide desktop retains the seven-seat crescent', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: CrescentSeating(
      aiPresent: true,
      player: CasinoSeat(label: 'Player', kind: 'You', width: 270),
    ))));
    expect(find.byKey(const ValueKey('casino-seats')), findsOneWidget);
    expect(find.byKey(const ValueKey('compact-occupied-seats')), findsNothing);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
