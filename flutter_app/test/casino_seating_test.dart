import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seats show human, AI and empty places without exposing AI cards', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(
        aiPresent: true,
        player: CasinoSeat(label: 'Player', kind: 'You', width: 160),
      ),
    ))));
    expect(find.byKey(const ValueKey('casino-seats')), findsOneWidget);
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('Cards hidden'), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(find.text('You'), findsOneWidget);
  });
}
