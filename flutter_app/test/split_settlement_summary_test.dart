import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('settled split hands show stacked cards and one combined net', (tester) async {
    const cards = [CardFace(Rank.eight, Suit.hearts), CardFace(Rank.three, Suit.spades)];
    const hands = [
      HandView('hand-a', cards, finished: true, surrendered: false,
        doubled: false, total: 11, wagerUnits: 5,
        settledOutcome: WagerOutcome.win, netResultUnits: 5),
      HandView('hand-b', cards, finished: true, surrendered: false,
        doubled: false, total: 11, wagerUnits: 5,
        settledOutcome: WagerOutcome.loss, netResultUnits: -5),
    ];
    const view = TableView(
      phase: SessionPhase.roundSettled, roundNumber: 1,
      potUnits: 100, reserveUnits: 20, viewerBalanceUnits: 100,
      viewerMainBetUnits: 5, viewerSideBetUnits: null, viewerReady: true,
      bettingPlayers: [], readyPlayers: [], seats: [SeatView('you', hands)],
      dealerCards: [], hiddenDealerCardCount: 0, activePlayerId: null,
      availableActions: {}, sideBetSettlementPending: false,
      contributionPerMemberUnits: 0,
    );
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: 'you')));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-hand-a'))).collapsed, isTrue);
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-hand-b'))).collapsed, isTrue);
    expect(find.text('+\$1.25'), findsOneWidget);
    expect(find.text('-\$1.25'), findsOneWidget);
    expect(find.text('\$0.00'), findsOneWidget);
    expect(find.textContaining('Net:'), findsNothing);
    expect(find.text('WIN!'), findsNothing);
    expect(find.text('LOSS'), findsNothing);
    expect(find.byKey(const ValueKey('combined-split-net')), findsOneWidget);
    expect(find.byKey(const ValueKey('settled-hand-result')), findsNothing);
    final handWrap = tester.widget<Wrap>(find.ancestor(
      of: find.byKey(const ValueKey('hand-hand-a')),
      matching: find.byType(Wrap)).first);
    expect(handWrap.spacing, 1);
    expect(tester.takeException(), isNull);
  });
}
