import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('four local split hands collapse except active hand', (tester) async {
    final hands = List.generate(4, (i) => HandView('you-h${i + 1}',
      const [CardFace(Rank.ace, Suit.spades), CardFace(Rank.two, Suit.hearts)],
      finished: false, surrendered: false, doubled: false,
      total: 13, wagerUnits: 5));
    final view = TableView(
      phase: SessionPhase.playerTurns, roundNumber: 1,
      potUnits: 100, reserveUnits: 20, viewerBalanceUnits: 100,
      viewerMainBetUnits: 5, viewerSideBetUnits: null, viewerReady: true,
      bettingPlayers: const ['you'], readyPlayers: const ['you'],
      seats: [SeatView('you', hands)], dealerCards: const [],
      hiddenDealerCardCount: 1, activePlayerId: 'you',
      availableActions: const {}, sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: 'you', activeHandId: 'you-h2')));
    for (var i = 1; i <= 4; i++) {
      final row = tester.widget<BlackjackCardRow>(
        find.byKey(ValueKey('cards-you-h$i')));
      expect(row.collapsed, i != 2);
      expect(find.byKey(ValueKey('hand-bet-you-h$i')), findsOneWidget);
    }
    final handWrap = tester.widget<Wrap>(find.ancestor(
      of: find.byKey(const ValueKey('hand-you-h2')),
      matching: find.byType(Wrap)).first);
    expect(handWrap.spacing, 1);
    expect(find.text('Hand 1'), findsNothing);
    expect(find.text('Hand 2'), findsNothing);
    expect(find.text('Bet: \$1.25'), findsNothing);
    expect(find.text('\$1.25'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('collapsed fan stays one card wide', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      BlackjackCardRow(compact: true, collapsed: true, cards: [
        CardFace(Rank.ace, Suit.spades),
        CardFace(Rank.two, Suit.hearts),
        CardFace(Rank.three, Suit.clubs),
      ]))));
    expect(tester.getSize(find.byKey(const ValueKey('collapsed-card-stack'))).width, 64);
  });
}
