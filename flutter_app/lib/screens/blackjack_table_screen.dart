import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:io' show Platform;
import '../layout/table_layout.dart';
import '../theme/casino_theme.dart';
import '../widgets/blackjack_card_row.dart';
import '../widgets/casino_seating.dart';
import '../widgets/dealer_felt_area.dart';
import '../widgets/hand_result_label.dart';
import '../widgets/participant_hand_display.dart';
import '../widgets/side_bet_result_label.dart';
import '../widgets/table_corner_stage.dart';
import '../widgets/mobile_landscape_table.dart';

class BlackjackTableScreen extends StatelessWidget {
  const BlackjackTableScreen({super.key, this.view, this.viewerId, this.controls,
    this.activeHandId, this.minimumBetUnits, this.maximumBetUnits,
    this.debugTableCashUnits,
    this.localSeatPosition = 4, this.onEmptySeatTap, this.onOccupiedSeatTap,
    this.participantPositions = const {}, this.participantNames = const {}})
      : assert(view == null || viewerId != null),
        assert(localSeatPosition >= 1 && localSeatPosition <= 7);
  final TableView? view;
  final String? viewerId;
  final Widget? controls;
  final String? activeHandId;
  final int? minimumBetUnits;
  final int? maximumBetUnits;
  /// Local-host-only diagnostic; intentionally absent from [TableView].
  final int? debugTableCashUnits;
  final int localSeatPosition;
  final ValueChanged<int>? onEmptySeatTap;
  final ValueChanged<int>? onOccupiedSeatTap;
  final Map<String, int> participantPositions;
  final Map<String, String> participantNames;
  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;
    final snapshot = view;
    final compact = layout.isCompact;
    final diagnosticStyle = TextStyle(
      color: gold, fontSize: 20, fontWeight: FontWeight.bold);
    final showDiagnostics = snapshot != null && debugTableCashUnits != null;
    Widget headerItem(String text, {
      Key? key,
      required int flex,
      required Alignment alignment,
      TextStyle? style,
    }) => Expanded(flex: flex, child: Align(
      alignment: alignment,
      child: FittedBox(fit: BoxFit.scaleDown, alignment: alignment,
        child: Text(text, key: key, style: style, maxLines: 1, softWrap: false))));
    final ownSeats = snapshot?.seats.where((s) => s.playerId == viewerId).toList() ?? <SeatView>[];
    final hands = [for (final seat in ownSeats) ...seat.hands];
    final publicHands = [
      for (final seat in snapshot?.seats ?? const <SeatView>[]) ...seat.hands,
    ];
    final mainSettlementFunding = snapshot?.phase == SessionPhase.settlementPending &&
        snapshot?.sideBetSettlementPending == false &&
        publicHands.isNotEmpty && publicHands.every((hand) => hand.finished);
    final collapseAllHands = mainSettlementFunding ||
        snapshot?.phase == SessionPhase.roundSettled;
    final others = snapshot?.seats.where((s) => s.playerId != viewerId).toList() ?? <SeatView>[];
    final otherIds = <String>{
      ...?snapshot?.bettingPlayers.where((id) => id != viewerId),
      for (final seat in others) seat.playerId,
    }.toList();
    final usedPositions = <int>{localSeatPosition};
    final otherPositions = <int>[];
    for (final id in otherIds) {
      final preferred = participantPositions[id];
      if (preferred != null && preferred >= 1 && preferred <= 7 &&
          !usedPositions.contains(preferred)) {
        otherPositions.add(preferred);
        usedPositions.add(preferred);
      } else {
        final available = <int>[3, 1, 2, 5, 6, 7, 4]
            .where((position) => !usedPositions.contains(position));
        if (available.isEmpty) break;
        final chosen = available.first;
        otherPositions.add(chosen);
        usedPositions.add(chosen);
      }
    }

    final ownSideResult = viewerId == null ? null : snapshot?.settledSideBets[viewerId];
    final showLocalSideResult = ownSideResult != null && hands.length == 1 &&
        hands.first.cards.length == 2 && !hands.first.finished &&
        !hands.first.surrendered && !hands.first.doubled;
    final splitSummary = hands.length > 1 && snapshot?.phase == SessionPhase.roundSettled;
    final combinedNet = hands.fold<int>(0, (total, hand) => total + (hand.netResultUnits ?? 0));
    final allHandsSettled = hands.every((hand) => hand.settledOutcome != null && hand.netResultUnits != null);
    final localSeat = CasinoSeat(label: 'Player', kind: 'You',
      width: hands.length > 1 ? (compact ? 320 : 480) : (compact ? 220 : 270),
      active: activeHandId != null,
      child: hands.isEmpty ? const Text('No cards dealt') : Column(
        mainAxisSize: MainAxisSize.min, children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: hands.length > 1 ? 1 : 8, runSpacing: 8,
            children: [for (var i = 0; i < hands.length; i++)
              Column(key: ValueKey('hand-${hands[i].handId}'),
                mainAxisSize: MainAxisSize.min, children: [
                  if (hands[i].total != null)
                    Text('${hands[i].total}',
                      key: ValueKey('hand-total-${hands[i].handId}'),
                      style: TextStyle(color: gold)),
                  const SizedBox(height: 2),
                  DecoratedBox(
                    decoration: BoxDecoration(border: Border(
                      bottom: BorderSide(
                        color: !splitSummary && activeHandId == hands[i].handId
                          ? gold : const Color(0x00000000), width: 2))),
                    child: BlackjackCardRow(
                      key: ValueKey('cards-${hands[i].handId}'),
                      cards: hands[i].cards,
                      compact: true,
                      collapsed: collapseAllHands || hands.length > 1 &&
                          (splitSummary || activeHandId != hands[i].handId))),
                  if (hands[i].wagerUnits != null)
                    Text(money(hands[i].wagerUnits!),
                      key: ValueKey('hand-bet-${hands[i].handId}'),
                      style: TextStyle(color: gold)),
                  if (hands[i].settledOutcome != null && hands[i].netResultUnits != null)
                    if (splitSummary)
                      Text(HandResultLabel.amountText(hands[i].netResultUnits!),
                        key: ValueKey('compact-result-${hands[i].handId}'),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12,
                          color: hands[i].netResultUnits! > 0 ? const Color(0xFF8FE1A3)
                              : hands[i].netResultUnits! < 0 ? const Color(0xFFFFB4AB)
                              : gold))
                    else
                      HandResultLabel(netUnits: hands[i].netResultUnits!)
                  else if (hands[i].surrendered)
                    const Text('Surrendered')
                  else if (hands[i].doubled)
                    const Text('Doubled down'),
                ]),
            ],
          ),
          if (splitSummary && allHandsSettled) ...[
            const SizedBox(height: 4),
            Text(HandResultLabel.amountText(combinedNet),
              key: const ValueKey('combined-split-net'),
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold,
                color: combinedNet > 0 ? const Color(0xFF8FE1A3)
                    : combinedNet < 0 ? const Color(0xFFFFB4AB) : gold)),
          ],
          if (showLocalSideResult)
            SideBetResultLabel(key: const ValueKey('local-side-result'),
              stakeUnits: ownSideResult.stakeUnits, won: ownSideResult.won),
        ],
      ),
    );

    final assignments = <SeatAssignment>[
      SeatAssignment(position: localSeatPosition, occupant: localSeat),
      for (var i = 0; i < otherIds.length && i < otherPositions.length; i++)
        SeatAssignment(position: otherPositions[i], occupant: CasinoSeat(
          label: participantNames[otherIds[i]] ?? 'Seat ${otherPositions[i]}',
          kind: participantPositions.containsKey(otherIds[i]) || i == 0
              ? 'AI player' : 'Player',
          active: snapshot?.activePlayerId == otherIds[i],
          width: others.where((seat) => seat.playerId == otherIds[i])
                  .any((seat) => seat.hands.isNotEmpty) ? 190 : 82,
          child: Builder(builder: (context) {
            final participantHands = [
              for (final seat in others.where((s) => s.playerId == otherIds[i]))
                ...seat.hands,
            ];
            final sideResult = snapshot?.settledSideBets[otherIds[i]];
            final multi = participantHands.length > 1;
            final settledMulti = multi && snapshot?.phase == SessionPhase.roundSettled &&
                participantHands.every((hand) => hand.settledOutcome != null && hand.netResultUnits != null);
            final net = participantHands.fold<int>(0,
                (sum, hand) => sum + (hand.netResultUnits ?? 0));
            final tallest = participantHands.fold<int>(0, (height, hand) {
              final proposed = 114 + (hand.cards.isEmpty ? 0 : hand.cards.length - 1) * 19;
              return proposed > height ? proposed : height;
            });
            return participantHands.isEmpty
              ? const Text('Waiting to deal', textAlign: TextAlign.center)
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  if (multi)
                    SizedBox(
                      key: ValueKey('participant-stack-fan-${otherIds[i]}'),
                      width: 64.0 + (participantHands.length - 1) * 32.0,
                      height: tallest.toDouble(),
                      child: Stack(clipBehavior: Clip.none, children: [
                        for (var handIndex = 0; handIndex < participantHands.length; handIndex++)
                          Positioned(left: handIndex * 32.0, bottom: 0,
                            child: ParticipantHandDisplay(
                              hand: participantHands[handIndex], compactMulti: true)),
                      ]),
                    )
                  else
                    ParticipantHandDisplay(
                      hand: participantHands.single, collapsed: collapseAllHands),
                  if (settledMulti) ...[
                    const SizedBox(height: 4),
                    Text(HandResultLabel.amountText(net),
                      key: ValueKey('participant-combined-net-${otherIds[i]}'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold,
                        color: net > 0 ? const Color(0xFF8FE1A3)
                            : net < 0 ? const Color(0xFFFFB4AB) : gold)),
                  ],
                  if (sideResult != null && !settledMulti)
                    SideBetResultLabel(key: ValueKey('side-result-${otherIds[i]}'),
                      stakeUnits: sideResult.stakeUnits, won: sideResult.won),
                ]);
          }),
        )),
    ];

    // Android phones use a dedicated bounded landscape stage. Desktop stays unchanged.
    if (Platform.isAndroid &&
        MediaQuery.sizeOf(context).width < 1100) {
      return Scaffold(
        key: const ValueKey('android-landscape-table'),
        backgroundColor: CasinoPalette.classicGreen.tableBackground,
        appBar: AppBar(
          toolbarHeight: 40,
          backgroundColor: CasinoPalette.classicGreen.tableBackground,
          title: Row(children: [
            headerItem("DanJay's Blackjack", flex: 3,
              alignment: Alignment.centerLeft),
            headerItem(snapshot == null ? 'Bankroll: --' :
              'Bankroll: ${money(snapshot.viewerBalanceUnits)}',
              key: const ValueKey('player-bankroll'),
              flex: 3, alignment: Alignment.centerRight,
              style: const TextStyle(fontSize: 16)),
          ]),
        ),
        body: SafeArea(child: MobileLandscapeTable(
          dealer: DealerFeltArea(
            cards: snapshot?.dealerCards ?? const <CardFace>[],
            hiddenCount: snapshot?.hiddenDealerCardCount ?? 0,
            finalTotal: snapshot?.dealerFinalTotal,
            finalSoft: snapshot?.dealerFinalSoft ?? false),
          player: localSeat,
          assignments: assignments,
          localSeatPosition: localSeatPosition,
          onEmptySeatTap: onEmptySeatTap,
          onOccupiedSeatTap: onOccupiedSeatTap,
          controls: controls,
        )),
      );
    }

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(
        title: Row(children: [
          headerItem('Local Blackjack Table', flex: showDiagnostics ? 3 : 5,
            alignment: Alignment.centerLeft),
          if (showDiagnostics) ...[
            headerItem('POT: ${money(snapshot.potUnits)}',
              key: const ValueKey('debug-pot-balance'),
              flex: 2, alignment: Alignment.center, style: diagnosticStyle),
            Expanded(flex: 3, child: Row(children: [
              headerItem('TABLE CASH: ${money(debugTableCashUnits!)}',
                key: const ValueKey('debug-table-cash'),
                flex: 1, alignment: Alignment.center, style: diagnosticStyle),
              headerItem('Your Bankroll: ${money(snapshot.viewerBalanceUnits)}',
                key: const ValueKey('player-bankroll'),
                flex: 1, alignment: Alignment.centerRight,
                style: diagnosticStyle),
            ])),
          ] else
            headerItem(snapshot == null
                ? 'Your Bankroll: Not started'
                : 'Your Bankroll: ${money(snapshot.viewerBalanceUnits)}',
              key: const ValueKey('player-bankroll'),
              flex: 3, alignment: Alignment.centerRight,
              style: diagnosticStyle),
        ]),
        backgroundColor: CasinoPalette.classicGreen.tableBackground,
      ),
      body: SafeArea(child: SingleChildScrollView(
        key: const ValueKey('table-scroll-region'),
        padding: EdgeInsets.all(layout.contentPadding),
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (minimumBetUnits != null) ...[
              Center(child: Wrap(key: const ValueKey('table-limits'),
                alignment: WrapAlignment.center,
                spacing: 18, runSpacing: 6, children: [
                  Text('TABLE MIN ${money(minimumBetUnits!)}',
                    style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  Text('TABLE MAX ${maximumBetUnits == null ? 'NO LIMIT' : money(maximumBetUnits!)}',
                    style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                ])),
              SizedBox(height: layout.controlSpacing),
            ],
            DealerFeltArea(
              cards: snapshot?.dealerCards ?? const <CardFace>[],
              hiddenCount: snapshot?.hiddenDealerCardCount ?? 0,
              finalTotal: snapshot?.dealerFinalTotal,
              finalSoft: snapshot?.dealerFinalSoft ?? false),
            SizedBox(height: layout.controlSpacing),
            TableCornerStage(
              seating: CrescentSeating(player: localSeat,
                aiPresent: otherIds.isNotEmpty, assignments: assignments,
                localSeatPosition: localSeatPosition,
                onEmptySeatTap: onEmptySeatTap,
                onOccupiedSeatTap: onOccupiedSeatTap),
              controls: controls),
          ]),
        )),
      )),
    );
  }
}
