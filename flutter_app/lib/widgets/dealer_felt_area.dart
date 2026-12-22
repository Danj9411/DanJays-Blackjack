import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'blackjack_card_row.dart';
import 'dealer_chip_tray.dart';

/// The tray is behind the dealer's hand; cards face the player side of the table.
/// Uses the same compact card renderer as player seats.
class DealerFeltArea extends StatelessWidget {
  const DealerFeltArea({super.key, required this.cards, this.hiddenCount = 0,
    this.finalTotal, this.finalSoft = false});
  final List<CardFace> cards;
  final int hiddenCount;
  final int? finalTotal;
  final bool finalSoft;

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(key: const ValueKey('dealer-felt-area'),
      mainAxisSize: MainAxisSize.min, children: [
        const DealerChipTray(),
        const SizedBox(height: 6),
        Text('Dealer', style: TextStyle(color: gold, fontSize: 14)),
        const SizedBox(height: 4),
        BlackjackCardRow(cards: cards, hiddenCount: hiddenCount, compact: true),
        if (finalTotal != null) ...[
          const SizedBox(height: 4),
          Text('Dealer total: $finalTotal${finalSoft ? ' (soft)' : ''}',
            key: const ValueKey('dealer-final-total'),
            style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        ],
      ]);
  }
}
