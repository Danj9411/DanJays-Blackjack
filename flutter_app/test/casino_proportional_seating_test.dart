import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('every betting circle is the same size including local player', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You',
        width: 270, child: Text('No cards dealt')),
        aiPresent: true))));
    final player = find.byKey(const ValueKey('betting-spot-Player'));
    final ai = find.byKey(const ValueKey('betting-spot-Seat 3'));
    final empty = find.byKey(const ValueKey('betting-spot-Seat 1'));
    expect(tester.getSize(player), tester.getSize(ai));
    expect(tester.getSize(ai), tester.getSize(empty));
    expect(tester.takeException(), isNull);
  });

  testWidgets('large desktop grows the entire stage without oversized circles', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You',
        width: 270, child: Text('No cards dealt')),
        aiPresent: true))));
    expect(tester.getSize(find.byKey(const ValueKey('casino-seats'))).height, 800);
    final player = find.byKey(const ValueKey('betting-spot-Player'));
    final ai = find.byKey(const ValueKey('betting-spot-Seat 3'));
    expect(tester.getSize(player), tester.getSize(ai));
    expect(tester.getSize(player).width, lessThan(100));
    expect(tester.takeException(), isNull);
  });
}
