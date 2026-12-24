import 'package:danjays_blackjack_app/widgets/side_bet_result_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('winning side wager displays one line with net gain', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: SideBetResultLabel(stakeUnits: 5, won: true),
    )));
    expect(find.text('Side Bet Won +\$11.25'), findsOneWidget);
    final label = tester.widget<Text>(find.text('Side Bet Won +\$11.25'));
    expect(label.maxLines, 1);
    expect(label.softWrap, false);
    expect(find.textContaining('Payout'), findsNothing);
  });

  testWidgets('losing side wager displays one line with net loss', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: SideBetResultLabel(stakeUnits: 5, won: false),
    )));
    expect(find.text('Side Bet Lost -\$1.25'), findsOneWidget);
    final label = tester.widget<Text>(find.text('Side Bet Lost -\$1.25'));
    expect(label.maxLines, 1);
    expect(label.softWrap, false);
  });
}
