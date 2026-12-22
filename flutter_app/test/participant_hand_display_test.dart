import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danjays_blackjack_flutter/widgets/participant_hand_display.dart';

void main() {
  testWidgets('AI hand displays public total and wager without early result', (tester) async {
    const hand = HandView('ai-hand', <CardFace>[],
      finished: false, surrendered: false, doubled: false,
      total: 17, wagerUnits: 20);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    expect(find.text('Total: 17'), findsOneWidget);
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
    expect(find.text('Total: 20'), findsOneWidget);
    expect(find.text('Bet: \$5.00'), findsOneWidget);
    expect(find.text('Win! +\$5.00'), findsOneWidget);
  });
}
