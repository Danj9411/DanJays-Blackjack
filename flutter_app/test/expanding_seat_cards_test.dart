import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('desktop seat content can grow beyond its old 130 pixel box',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(
      width: 900,
      child: CrescentSeating(
        player: const CasinoSeat(label: 'Player', kind: 'You',
          child: SizedBox(key: ValueKey('large-hand'),
            width: 240, height: 210)),
        aiPresent: false,
      ),
    )))));
    expect(find.byKey(const ValueKey('large-hand')), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('large-hand'))).height, 210);
    expect(tester.getSize(find.byKey(const ValueKey('large-hand'))).width, 240);
  });
}
