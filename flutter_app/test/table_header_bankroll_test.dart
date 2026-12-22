import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('bankroll appears in the table header above the dealer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BlackjackTableScreen()));
    final bankroll = find.byKey(const ValueKey('player-bankroll'));
    final dealer = find.byKey(const ValueKey('dealer-felt-area'));
    expect(bankroll, findsOneWidget);
    expect(dealer, findsOneWidget);
    expect(tester.getTopLeft(bankroll).dy, lessThan(tester.getTopLeft(dealer).dy));
    expect(tester.takeException(), isNull);
  });
}
