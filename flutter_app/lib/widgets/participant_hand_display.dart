import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'blackjack_card_row.dart';
import 'hand_result_label.dart';

/// Compact public information for any non-local player's hand.
/// Results are shown only when the public projection has settled them.
class ParticipantHandDisplay extends StatelessWidget {
  const ParticipantHandDisplay({super.key, required this.hand, this.handNumber});

  final HandView hand;
  final int? handNumber;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (handNumber != null)
        Text('Hand $handNumber', style: TextStyle(color: gold, fontSize: 11)),
      if (hand.total != null)
        Text('Total: ${hand.total}${hand.isSoft ? ' (soft)' : ''}',
          key: ValueKey('participant-total-${hand.handId}'),
          style: TextStyle(color: gold, fontSize: 12)),
      BlackjackCardRow(cards: hand.cards, compact: true),
      if (hand.wagerUnits != null)
        Text('Bet: ${money(hand.wagerUnits!)}',
          key: ValueKey('participant-bet-${hand.handId}'),
          style: TextStyle(color: gold, fontSize: 12)),
      if (hand.settledOutcome != null && hand.netResultUnits != null)
        HandResultLabel(outcome: hand.settledOutcome!, netUnits: hand.netResultUnits!)
      else if (hand.surrendered)
        const Text('Surrendered')
      else if (hand.doubled)
        const Text('Doubled down'),
    ]);
  }
}
