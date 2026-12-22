import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../layout/table_layout.dart';
import '../theme/casino_theme.dart';
import '../widgets/blackjack_card_row.dart';
import '../widgets/casino_seating.dart';
import '../widgets/hand_result_label.dart';
import '../widgets/participant_hand_display.dart';
import '../widgets/table_status_panel.dart';

/// Uses only the player-specific public projection, never the mutable engine.
class BlackjackTableScreen extends StatelessWidget {
  const BlackjackTableScreen({super.key, this.view, this.viewerId, this.controls,
    this.activeHandId, this.minimumBetUnits, this.maximumBetUnits,
    this.localSeatPosition = 4, this.onEmptySeatTap,
    this.participantPositions = const {}})
      : assert(view == null || viewerId != null),
        assert(localSeatPosition >= 1 && localSeatPosition <= 7);
  final TableView? view;
  final String? viewerId;
  final Widget? controls;
  final String? activeHandId;
  final int? minimumBetUnits;
  final int? maximumBetUnits;
  final int localSeatPosition;
  final ValueChanged<int>? onEmptySeatTap;
  final Map<String, int> participantPositions;
  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;
    final snapshot = view;
    final compact = layout.isCompact;
    final ownSeats = snapshot?.seats.where((s) => s.playerId == viewerId).toList() ?? <SeatView>[];
    final hands = [for (final seat in ownSeats) ...seat.hands];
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

    Widget area(String heading, Widget contents) => Container(
      width: double.infinity, padding: EdgeInsets.all(layout.contentPadding),
      decoration: BoxDecoration(color: const Color(0xFF0C3022),
        border: Border.all(color: gold), borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Text(heading, style: TextStyle(color: gold, fontSize: 20)),
        SizedBox(height: layout.controlSpacing), contents,
      ]),
    );

    final localSeat = CasinoSeat(label: 'Player', kind: 'You',
      width: hands.length > 1 ? (compact ? 320 : 480) : (compact ? 220 : 270),
      active: activeHandId != null,
      child: hands.isEmpty ? const Text('No cards dealt') : Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.start,
        spacing: 8, runSpacing: 8,
        children: [for (var i = 0; i < hands.length; i++)
          Container(key: ValueKey('hand-${hands[i].handId}'),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(border: Border.all(
              color: activeHandId == hands[i].handId ? gold : const Color(0x55777777),
              width: activeHandId == hands[i].handId ? 3 : 1),
              borderRadius: BorderRadius.circular(10)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Hand ${i + 1}${hands[i].wagerUnits == null ? '' : ' ${money(hands[i].wagerUnits!)}'}${activeHandId == hands[i].handId ? ' - YOUR TURN' : ''}',
                style: TextStyle(color: gold)),
              const SizedBox(height: 6),
              BlackjackCardRow(cards: hands[i].cards, compact: true),
              if (hands[i].total != null)
                Text('Total: ${hands[i].total}${hands[i].isSoft ? ' (soft)' : ''}',
                  key: ValueKey('hand-total-${hands[i].handId}'),
                  style: TextStyle(color: gold)),
              if (hands[i].settledOutcome != null && hands[i].netResultUnits != null)
                HandResultLabel(outcome: hands[i].settledOutcome!,
                  netUnits: hands[i].netResultUnits!)
              else if (hands[i].surrendered)
                const Text('Surrendered')
              else if (hands[i].doubled)
                const Text('Doubled down'),
            ]),
          ),
        ],
      ),
    );

    final assignments = <SeatAssignment>[
      SeatAssignment(position: localSeatPosition, occupant: localSeat),
      for (var i = 0; i < otherIds.length && i < otherPositions.length; i++)
        SeatAssignment(position: otherPositions[i], occupant: CasinoSeat(
          label: 'Seat ${otherPositions[i]}',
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
            return participantHands.isEmpty
              ? const Text('Waiting to deal', textAlign: TextAlign.center)
              : Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6,
                  children: [for (var handIndex = 0;
                      handIndex < participantHands.length; handIndex++)
                    ParticipantHandDisplay(
                      hand: participantHands[handIndex],
                      handNumber: participantHands.length > 1 ? handIndex + 1 : null,
                    )]);
          }),
        )),
    ];

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(title: const Text('Local Blackjack Table'),
        backgroundColor: CasinoPalette.classicGreen.tableBackground),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: EdgeInsets.all(layout.contentPadding),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (minimumBetUnits != null) ...[
              Wrap(key: const ValueKey('table-limits'), alignment: WrapAlignment.center,
                spacing: 24, runSpacing: 6, children: [
                  Text('TABLE MIN ${money(minimumBetUnits!)}',
                    style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  Text('TABLE MAX ${maximumBetUnits == null ? 'NO LIMIT' : money(maximumBetUnits!)}',
                    style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                ]),
              SizedBox(height: layout.controlSpacing),
            ],
            area('Dealer', Column(mainAxisSize: MainAxisSize.min, children: [
              BlackjackCardRow(cards: snapshot?.dealerCards ?? const <CardFace>[],
                hiddenCount: snapshot?.hiddenDealerCardCount ?? 0, compact: compact),
              if (snapshot?.dealerFinalTotal != null) ...[
                const SizedBox(height: 6),
                Text('Dealer total: ${snapshot!.dealerFinalTotal}${snapshot.dealerFinalSoft ? ' (soft)' : ''}',
                  key: const ValueKey('dealer-final-total'),
                  style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
              ],
            ])),
            SizedBox(height: layout.controlSpacing),
            if (snapshot != null) ...[
              TableStatusPanel(view: snapshot),
              SizedBox(height: layout.controlSpacing),
            ],
            CrescentSeating(player: localSeat, aiPresent: otherIds.isNotEmpty,
              assignments: assignments, onEmptySeatTap: onEmptySeatTap),
            SizedBox(height: layout.controlSpacing),
            Text(snapshot == null ? 'Your Bankroll: Not started'
                : 'Your Bankroll: ${money(snapshot.viewerBalanceUnits)}',
              key: const ValueKey('player-bankroll'),
              style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            SizedBox(height: layout.controlSpacing),
            if (controls != null) controls! else
              Text(snapshot?.phase == SessionPhase.betting
                ? 'Betting open: choose a wager in the next step.'
                : 'Betting and dealing are coming next.'),
          ]),
        ),
      ))),
    );
  }
}
