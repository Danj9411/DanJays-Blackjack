import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_app/widgets/participant_hand_display.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AI hand displays numeric total and wager without early result', (tester) async {
    const hand = HandView('ai-hand', <CardFace>[],
      finished: false, surrendered: false, doubled: false,
      total: 17, wagerUnits: 20);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    expect(find.text('17'), findsOneWidget);
    expect(find.textContaining('Total:'), findsNothing);
    expect(find.text('Bet: \$5.00'), findsOneWidget);
    expect(find.byKey(const ValueKey('settled-hand-result')), findsNothing);
  });

  testWidgets('AI hand shows outcome only when settled', (tester) async {
    const hand = HandView('ai-hand', <CardFace>[],
      finished: true, surrendered: false, doubled: false,
      total: 20, wagerUnits: 20,
      settledOutcome: WagerOutcome.win, netResultUnits: 20);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    expect(find.text('20'), findsOneWidget);
    expect(find.textContaining('Total:'), findsNothing);
    expect(find.text('Bet: \$5.00'), findsOneWidget);
    expect(find.text('+\$5.00'), findsOneWidget);
    expect(find.textContaining('Win!'), findsNothing);
  });

  testWidgets('participant 21 displays only the number', (tester) async {
    const hand = HandView('ai-blackjack', <CardFace>[],
      finished: true, surrendered: false, doubled: false,
      isNatural: true, total: 21);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    expect(find.text('21'), findsOneWidget);
    expect(find.text('BLACKJACK!'), findsNothing);
    expect(find.textContaining('Total:'), findsNothing);
  });
}
