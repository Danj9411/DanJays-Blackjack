import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('only empty seats send selection callbacks', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CrescentSeating(
      player: const SizedBox.shrink(), aiPresent: false,
      assignments: const [
        SeatAssignment(position: 4,
          occupant: CasinoSeat(label: 'Seat 4', kind: 'You')),
      ],
      onEmptySeatTap: (seat) => selected = seat,
    ))));
    await tester.tap(find.byKey(const ValueKey('empty-seat-action-2')));
    expect(selected, 2);
    expect(find.byKey(const ValueKey('empty-seat-action-4')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
