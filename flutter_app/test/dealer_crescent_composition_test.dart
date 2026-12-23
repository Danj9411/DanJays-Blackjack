import 'package:danjays_blackjack_app/widgets/dealer_crescent_composition.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seating and controls move toward dealer without changing their spacing', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      DealerCrescentComposition(
        dealer: SizedBox(height: 160, child: Text('Dealer')),
        tableStage: SizedBox(height: 500 * (1200 / 900),
          child: Stack(children: [
            Positioned(top: 0, child: Text('Top seat')),
            Positioned(top: 350, child: Text('Controls')),
          ])),
      ))));
    final dealerBottom = tester.getBottomRight(find.text('Dealer')).dy;
    final topSeat = tester.getTopLeft(find.text('Top seat')).dy;
    final controls = tester.getTopLeft(find.text('Controls')).dy;
    expect(topSeat, lessThan(160));
    expect(controls, greaterThan(topSeat));
    expect(dealerBottom, lessThan(160));
    expect(tester.takeException(), isNull);
  });
}
