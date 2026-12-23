import 'package:danjays_blackjack_app/widgets/dealer_felt_area.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dealer tray sits above horizontal cards and hole card stays hidden', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(
      child: DealerFeltArea(cards: <CardFace>[], hiddenCount: 1),
    ))));
    final tray = find.byKey(const ValueKey('dealer-chip-tray'));
    final fan = find.byKey(const ValueKey('dealer-horizontal-fan'));
    expect(tray, findsOneWidget);
    expect(fan, findsOneWidget);
    expect(tester.getTopLeft(tray).dy, lessThan(tester.getTopLeft(fan).dy));
    expect(find.bySemanticsLabel('Face-down card'), findsOneWidget);
    expect(find.byKey(const ValueKey('dealer-final-total')), findsNothing);
    expect(find.textContaining('Shared Pot'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dealer final total appears only when supplied', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(
      child: DealerFeltArea(cards: <CardFace>[], finalTotal: 19),
    ))));
    expect(find.text('Dealer total: 19'), findsOneWidget);
  });
}
