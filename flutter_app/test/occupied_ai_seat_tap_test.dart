import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('occupied AI seat invokes seat-specific management callback',
      (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(
        aiPresent: true,
        player: const CasinoSeat(label: 'Player', kind: 'You'),
        onOccupiedSeatTap: (position) => selected = position,
        assignments: const [
          SeatAssignment(position: 3,
            occupant: CasinoSeat(label: 'Seat 3', kind: 'AI player')),
          SeatAssignment(position: 4,
            occupant: CasinoSeat(label: 'Player', kind: 'You')),
        ],
      ),
    ))));
    expect(find.byKey(const ValueKey('occupied-seat-action-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('occupied-seat-action-4')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('occupied-seat-action-3')));
    expect(selected, 3);
  });

  testWidgets('empty seat still uses its existing callback', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(
        aiPresent: false,
        player: const CasinoSeat(label: 'Player', kind: 'You'),
        onEmptySeatTap: (position) => selected = position,
        assignments: const [
          SeatAssignment(position: 4,
            occupant: CasinoSeat(label: 'Player', kind: 'You')),
        ],
      ),
    ))));
    await tester.tap(find.byKey(const ValueKey('empty-seat-action-2')));
    expect(selected, 2);
  });
}
