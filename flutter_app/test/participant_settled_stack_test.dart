import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_app/widgets/participant_hand_display.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const cards = [
    CardFace(Rank.two, Suit.hearts),
    CardFace(Rank.three, Suit.clubs),
    CardFace(Rank.four, Suit.spades),
    CardFace(Rank.five, Suit.diamonds),
  ];

  testWidgets('settled participant hand stacks even without a split', (tester) async {
    const hand = HandView('ai-h1', cards, finished: true,
      surrendered: false, doubled: false, total: 14, wagerUnits: 5,
      settledOutcome: WagerOutcome.loss, netResultUnits: -5);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    final row = tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('participant-cards-ai-h1')));
    expect(row.collapsed, isTrue);
    expect(find.text('Loss -\$1.25'), findsOneWidget);
  });

  testWidgets('unsettled participant hand remains fanned', (tester) async {
    const hand = HandView('ai-h2', cards, finished: false,
      surrendered: false, doubled: false, total: 14, wagerUnits: 5);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      ParticipantHandDisplay(hand: hand))));
    final row = tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('participant-cards-ai-h2')));
    expect(row.collapsed, isFalse);
  });
}
