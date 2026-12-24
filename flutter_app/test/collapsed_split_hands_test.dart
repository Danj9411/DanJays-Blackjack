import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/widgets/blackjack_card_row.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _fundingCards = [
  CardFace(Rank.ace, Suit.spades),
  CardFace(Rank.two, Suit.hearts),
];

HandView _fundingHand(String id, {List<CardFace> cards = _fundingCards,
    bool finished = true,
    WagerOutcome? outcome, int? netUnits}) => HandView(id, cards,
  finished: finished, surrendered: false, doubled: false,
  total: 13, wagerUnits: 5, settledOutcome: outcome, netResultUnits: netUnits);

TableView _fundingView({required List<SeatView> seats,
    bool sideBetSettlementPending = false,
    SessionPhase phase = SessionPhase.settlementPending}) => TableView(
  phase: phase, roundNumber: 1, potUnits: 100, reserveUnits: 20,
  viewerBalanceUnits: 100, viewerMainBetUnits: 5, viewerSideBetUnits: null,
  viewerReady: true, bettingPlayers: const ['you', 'ai'],
  readyPlayers: const ['you', 'ai'], seats: seats, dealerCards: const [],
  hiddenDealerCardCount: 1, activePlayerId: null, availableActions: const {},
  sideBetSettlementPending: sideBetSettlementPending,
  contributionPerMemberUnits: 0,
);

Future<void> _pumpTable(WidgetTester tester, TableView view,
    {String? activeHandId}) async {
  await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
    view: view, viewerId: 'you', activeHandId: activeHandId,
    participantPositions: const {'ai': 3},
  )));
}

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

  testWidgets('main-hand funding collapses local single hand', (tester) async {
    await _pumpTable(tester, _fundingView(seats: [
      SeatView('you', [_fundingHand('you-h1')]),
      SeatView('ai', [_fundingHand('ai-h1')]),
    ]));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-you-h1'))).collapsed, isTrue);
  });

  testWidgets('main-hand funding collapses opponent single hand', (tester) async {
    await _pumpTable(tester, _fundingView(seats: [
      SeatView('you', [_fundingHand('you-h1')]),
      SeatView('ai', [_fundingHand('ai-h1')]),
    ]));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('participant-cards-ai-h1'))).collapsed, isTrue);
  });

  testWidgets('side-bet funding preserves normal single-hand layouts', (tester) async {
    await _pumpTable(tester, _fundingView(sideBetSettlementPending: true, seats: [
      SeatView('you', [_fundingHand('you-h1')]),
      SeatView('ai', [_fundingHand('ai-h1')]),
    ]));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-you-h1'))).collapsed, isFalse);
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('participant-cards-ai-h1'))).collapsed, isFalse);
  });

  testWidgets('unfinished public hands prevent main-funding collapse', (tester) async {
    await _pumpTable(tester, _fundingView(seats: [
      SeatView('you', [_fundingHand('you-h1')]),
      SeatView('ai', [
        _fundingHand('ai-h1'),
        // Split 21 can still require a decision; its total does not finish it.
        const HandView('ai-h2', [
          CardFace(Rank.ace, Suit.spades), CardFace(Rank.king, Suit.hearts),
        ], finished: false, surrendered: false, doubled: false, total: 21),
      ]),
    ]));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-you-h1'))).collapsed, isFalse);
  });

  testWidgets('main-hand results stay hidden during settlement funding', (tester) async {
    await _pumpTable(tester, _fundingView(seats: [
      SeatView('you', [_fundingHand('you-h1')]),
      SeatView('ai', [_fundingHand('ai-h1')]),
    ]));
    expect(find.byKey(const ValueKey('settled-hand-result')), findsNothing);
    expect(find.byKey(const ValueKey('participant-combined-net-ai')), findsNothing);
    expect(find.text('WIN!'), findsNothing);
    expect(find.text('LOSS'), findsNothing);
  });

  testWidgets('funding collapse preserves split-hand geometry', (tester) async {
    final view = _fundingView(seats: [
      SeatView('you', [
        _fundingHand('you-h1'),
        _fundingHand('you-h2', cards: [
          ..._fundingCards,
          const CardFace(Rank.three, Suit.clubs),
          const CardFace(Rank.four, Suit.diamonds),
        ]),
      ]),
      SeatView('ai', [
        _fundingHand('ai-h1'),
        _fundingHand('ai-h2', cards: [
          ..._fundingCards,
          const CardFace(Rank.three, Suit.clubs),
        ]),
        _fundingHand('ai-h3', cards: [
          ..._fundingCards,
          const CardFace(Rank.three, Suit.clubs),
          const CardFace(Rank.four, Suit.diamonds),
        ]),
      ]),
    ]);
    await _pumpTable(tester, view, activeHandId: 'you-h1');
    for (final id in const ['you-h1', 'you-h2']) {
      expect(tester.widget<BlackjackCardRow>(
        find.byKey(ValueKey('cards-$id'))).collapsed, isTrue);
    }
    final handWrap = tester.widget<Wrap>(find.ancestor(
      of: find.byKey(const ValueKey('hand-you-h1')),
      matching: find.byType(Wrap)).first);
    expect(handWrap.spacing, 1);
    expect(handWrap.crossAxisAlignment, WrapCrossAlignment.end);
    expect(tester.getBottomLeft(
      find.byKey(const ValueKey('cards-you-h1'))).dy,
      closeTo(tester.getBottomLeft(
        find.byKey(const ValueKey('cards-you-h2'))).dy, 1));
    final fan = find.byKey(const ValueKey('participant-stack-fan-ai'));
    expect(tester.getSize(fan).width, 128);
    final stack = tester.widget<Stack>(find.descendant(
      of: fan, matching: find.byType(Stack)).first);
    final positioned = stack.children.cast<Positioned>().toList();
    expect(positioned.map((child) => child.left),
      [0, 32, 64]);
    expect(positioned.map((child) => child.bottom), [0, 0, 0]);
    expect(positioned.map((child) => child.top), [null, null, null]);
    for (final id in const ['ai-h1', 'ai-h2', 'ai-h3']) {
      expect(tester.getBottomLeft(
        find.byKey(ValueKey('participant-cards-$id'))).dy,
        closeTo(tester.getBottomLeft(fan).dy, 1));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('all cards stay collapsed in the next-round phase', (tester) async {
    await _pumpTable(tester, _fundingView(phase: SessionPhase.roundSettled, seats: [
      SeatView('you', [_fundingHand('you-h1',
        outcome: WagerOutcome.win, netUnits: 5)]),
      SeatView('ai', [_fundingHand('ai-h1',
        outcome: WagerOutcome.loss, netUnits: -5)]),
    ]));
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('cards-you-h1'))).collapsed, isTrue);
    expect(tester.widget<BlackjackCardRow>(
      find.byKey(const ValueKey('participant-cards-ai-h1'))).collapsed, isTrue);
  });

  testWidgets('all local split hands stay collapsed after settlement', (tester) async {
    await _pumpTable(tester, _fundingView(phase: SessionPhase.roundSettled, seats: [
      SeatView('you', [
        _fundingHand('you-h1', outcome: WagerOutcome.win, netUnits: 5),
        _fundingHand('you-h2', outcome: WagerOutcome.loss, netUnits: -5),
        _fundingHand('you-h3', outcome: WagerOutcome.push, netUnits: 0),
      ]),
      SeatView('ai', [
        _fundingHand('ai-h1', outcome: WagerOutcome.win, netUnits: 5),
        _fundingHand('ai-h2', outcome: WagerOutcome.loss, netUnits: -5),
      ]),
    ]));
    for (final id in const ['you-h1', 'you-h2', 'you-h3']) {
      expect(tester.widget<BlackjackCardRow>(
        find.byKey(ValueKey('cards-$id'))).collapsed, isTrue);
    }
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
