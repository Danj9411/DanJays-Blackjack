import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'blackjack_card_row.dart';
import 'hand_result_label.dart';
import 'hand_total_label.dart';

/// Compact public information for any non-local player's hand.
/// Results are shown only when the public projection has settled them.
class ParticipantHandDisplay extends StatelessWidget {
  const ParticipantHandDisplay({super.key, required this.hand, this.handNumber,
    this.collapsed = false, this.compactMulti = false});

  final HandView hand;
  final int? handNumber;
  final bool collapsed;
  /// Multiple public hands share one narrow overlapping stack group.
  /// Their combined financial result is displayed by the parent seat.
  final bool compactMulti;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (handNumber != null && !compactMulti)
        Text('Hand $handNumber', style: TextStyle(color: gold, fontSize: 11)),
      if (hand.total != null)
        Text(handTotalLabel(hand),
          key: ValueKey('participant-total-${hand.handId}'),
          style: TextStyle(color: gold, fontSize: 12)),
      BlackjackCardRow(key: ValueKey('participant-cards-${hand.handId}'),
        cards: hand.cards, compact: true,
        collapsed: collapsed || compactMulti || hand.settledOutcome != null),
      if (hand.wagerUnits != null && !compactMulti)
        Text('Bet: ${money(hand.wagerUnits!)}',
          key: ValueKey('participant-bet-${hand.handId}'),
          style: TextStyle(color: gold, fontSize: 12)),
      if (!compactMulti) ...[
        if (hand.settledOutcome != null && hand.netResultUnits != null)
          HandResultLabel(outcome: hand.settledOutcome!, netUnits: hand.netResultUnits!)
        else if (hand.surrendered)
          const Text('Surrendered')
        else if (hand.doubled)
          const Text('Doubled down'),
      ],
    ]);
  }
}
