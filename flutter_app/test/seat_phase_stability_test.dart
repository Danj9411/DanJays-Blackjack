import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('occupied seat name stays fixed when cards are dealt', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Widget table(String content) => MaterialApp(home: Scaffold(body:
      CrescentSeating(player: CasinoSeat(label: 'Player', kind: 'You',
        child: Text(content)), aiPresent: true)));

    await tester.pumpWidget(table('No cards dealt'));
    final before = tester.getTopLeft(find.text('Player'));
    final emptyBefore = tester.getTopLeft(find.byKey(const ValueKey('betting-spot-Seat 1')));
    await tester.pumpWidget(table('Total: 20, cards dealt'));
    final after = tester.getTopLeft(find.text('Player'));
    final emptyAfter = tester.getTopLeft(find.byKey(const ValueKey('betting-spot-Seat 1')));
    expect(after, before);
    expect(emptyAfter, emptyBefore);
    expect(tester.takeException(), isNull);
  });
}
