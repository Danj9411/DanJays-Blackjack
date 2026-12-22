import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/table_layout.dart';
import '../theme/casino_theme.dart';
import '../widgets/blackjack_card_row.dart';

/// Displays a player-specific backend projection, never the mutable engine.
class BlackjackTableScreen extends StatelessWidget {
  const BlackjackTableScreen({
    super.key,
    this.view,
    this.viewerId,
    this.controls,
  }) : assert(view == null || viewerId != null);

  final TableView? view;
  final String? viewerId;
  final Widget? controls;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;
    final snapshot = view;
    final compact = layout.isCompact;
    final viewerSeats = snapshot == null
        ? const <SeatView>[]
        : snapshot.seats.where((seat) => seat.playerId == viewerId).toList();

    Widget area(String heading, Widget contents) => Container(
          width: double.infinity,
          padding: EdgeInsets.all(layout.contentPadding),
          decoration: BoxDecoration(
            color: const Color(0xFF0C3022),
            border: Border.all(color: gold),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(heading, style: TextStyle(color: gold, fontSize: 20)),
              SizedBox(height: layout.controlSpacing),
              contents,
            ],
          ),
        );

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(
        title: const Text('Local Blackjack Table'),
        backgroundColor: CasinoPalette.classicGreen.tableBackground,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.contentPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  area(
                    'Dealer',
                    BlackjackCardRow(
                      cards: snapshot?.dealerCards ?? const <CardFace>[],
                      hiddenCount: snapshot?.hiddenDealerCardCount ?? 0,
                      compact: compact,
                    ),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 24,
                    runSpacing: 8,
                    children: [
                      Text(snapshot == null
                          ? 'Shared Pot: Not started'
                          : 'Shared Pot: ${money(snapshot.potUnits)}'),
                      Text(snapshot == null
                          ? 'Bankroll: Not started'
                          : 'Bankroll: ${money(snapshot.viewerBalanceUnits)}'),
                    ],
                  ),
                  SizedBox(height: layout.controlSpacing),
                  area(
                    'Player',
                    viewerSeats.isEmpty ||
                            viewerSeats.every((seat) => seat.hands.isEmpty)
                        ? const Text('No cards dealt')
                        : Column(
                            children: [
                              for (final seat in viewerSeats)
                                for (final hand in seat.hands) ...[
                                  BlackjackCardRow(
                                    cards: hand.cards,
                                    compact: compact,
                                  ),
                                  SizedBox(height: layout.controlSpacing),
                                ],
                            ],
                          ),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  if (controls != null)
                    controls!
                  else
                    Text(snapshot?.phase == SessionPhase.betting
                        ? 'Betting open: choose a wager in the next step.'
                        : 'Betting and dealing are coming next.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
