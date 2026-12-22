import 'package:danjays_blackjack_app/widgets/blackjack_action_button.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every backend action has a readable label', () {
    expect(BlackjackActionButton.label(PlayerAction.hit), 'Hit');
    expect(BlackjackActionButton.label(PlayerAction.stand), 'Stand');
    expect(BlackjackActionButton.label(PlayerAction.doubleDown), 'Double Down');
    expect(BlackjackActionButton.label(PlayerAction.split), 'Split');
    expect(BlackjackActionButton.label(PlayerAction.surrender), 'Surrender');
  });

  testWidgets('primary and secondary action buttons invoke their callbacks', (tester) async {
    var presses = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [
      BlackjackActionButton(action: PlayerAction.hit, onPressed: () => presses++),
      BlackjackActionButton(action: PlayerAction.split, onPressed: () => presses++),
    ]))));
    expect(find.widgetWithText(FilledButton, 'Hit'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Split'), findsOneWidget);
    await tester.tap(find.text('Hit'));
    await tester.tap(find.text('Split'));
    expect(presses, 2);
  });
}
