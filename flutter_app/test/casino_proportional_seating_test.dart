import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('occupied seats show names, while vacant seats retain circles', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You',
        width: 270, child: Text('No cards dealt')),
        aiPresent: true))));
    expect(find.byKey(const ValueKey('betting-spot-Player')), findsNothing);
    expect(find.byKey(const ValueKey('betting-spot-Seat 3')), findsNothing);
    final empty = find.byKey(const ValueKey('betting-spot-Seat 1'));
    expect(empty, findsOneWidget);
    expect(tester.getSize(empty), const Size(46, 46));
    expect(find.text('Player'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large desktop grows the stage while empty circles stay modest', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You',
        width: 270, child: Text('No cards dealt')),
        aiPresent: true))));
    expect(tester.getSize(find.byKey(const ValueKey('casino-seats'))).height, 800);
    final empty = find.byKey(const ValueKey('betting-spot-Seat 1'));
    expect(tester.getSize(empty).width, lessThan(100));
    expect(tester.takeException(), isNull);
  });
}
