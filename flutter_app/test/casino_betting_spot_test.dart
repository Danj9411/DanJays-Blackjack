import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('occupied seat shows public cards above its name without a circle', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(
      child: CasinoSeat(label: 'Seat 2', kind: 'AI player', width: 190,
        child: Text('Public cards')),
    ))));
    final cards = find.text('Public cards');
    final label = find.text('Seat 2');
    expect(cards, findsOneWidget);
    expect(label, findsOneWidget);
    expect(find.byKey(const ValueKey('betting-spot-Seat 2')), findsNothing);
    expect(tester.getTopLeft(cards).dy, lessThan(tester.getTopLeft(label).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty seat retains its visible betting circle', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(
      child: CasinoSeat(label: 'Seat 2', kind: 'Empty'),
    ))));
    final spot = find.byKey(const ValueKey('betting-spot-Seat 2'));
    final label = find.text('Seat 2');
    expect(spot, findsOneWidget);
    expect(tester.getTopLeft(spot).dy, lessThan(tester.getTopLeft(label).dy));
    expect(tester.takeException(), isNull);
  });
}
