import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:danjays_blackjack_flutter/widgets/side_bet_result_label.dart';

void main() {
  testWidgets('winning side wager shows stake, gross payout, and net', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: SideBetResultLabel(stakeUnits: 5, won: true),
    )));
    expect(find.text('SIDE BET WON'), findsOneWidget);
    expect(find.text('Stake \$1.25'), findsOneWidget);
    expect(find.text('Payout \$12.50 (net +\$11.25)'), findsOneWidget);
  });

  testWidgets('losing side wager shows its net loss', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: SideBetResultLabel(stakeUnits: 5, won: false),
    )));
    expect(find.text('SIDE BET LOST'), findsOneWidget);
    expect(find.text('Stake \$1.25'), findsOneWidget);
    expect(find.text('Net -\$1.25'), findsOneWidget);
  });
}
