import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'blackjack_card_row.dart';
import 'dealer_chip_tray.dart';

/// The dealer's footprint stays constant across betting, dealing and settlement.
/// Otherwise a changing card count pushes the entire crescent down the screen.
class DealerFeltArea extends StatelessWidget {
  const DealerFeltArea({super.key, required this.cards, this.hiddenCount = 0,
    this.finalTotal, this.finalSoft = false});
  final List<CardFace> cards;
  final int hiddenCount;
  final int? finalTotal;
  final bool finalSoft;

  static const double fixedHeight = 230;

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return SizedBox(
      key: const ValueKey('dealer-felt-area'),
      height: fixedHeight,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const DealerChipTray(),
        const SizedBox(height: 6),
        Text('Dealer', style: TextStyle(color: gold, fontSize: 14)),
        const SizedBox(height: 4),
        // Card content changes, but its allotted space does not.
        SizedBox(height: 144, width: 240,
          child: FittedBox(fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: BlackjackCardRow(
              cards: cards, hiddenCount: hiddenCount, compact: true))),
        if (finalTotal != null)
          Text('Dealer total: $finalTotal${finalSoft ? ' (soft)' : ''}',
            key: const ValueKey('dealer-final-total'),
            style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
