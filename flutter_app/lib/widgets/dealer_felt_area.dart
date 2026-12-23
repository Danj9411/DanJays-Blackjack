import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'blackjack_card_widget.dart';
import 'dealer_chip_tray.dart';

/// The dealer has room to spread cards horizontally, unlike player seats.
/// Keeping this area fixed-height prevents the crescent shifting by phase.
class DealerFeltArea extends StatelessWidget {
  const DealerFeltArea({super.key, required this.cards, this.hiddenCount = 0,
    this.finalTotal, this.finalSoft = false});
  final List<CardFace> cards;
  final int hiddenCount;
  final int? finalTotal;
  final bool finalSoft;

  static const double fixedHeight = 175;
  static const double cardStep = 25;

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    final count = cards.length + hiddenCount;
    final cardRow = count == 0
        ? const Text('No cards dealt')
        : SizedBox(
            key: const ValueKey('dealer-horizontal-fan'),
            width: BlackjackCardWidget.compactWidth + (count - 1) * cardStep,
            height: BlackjackCardWidget.compactHeight,
            child: Stack(children: [
              for (var i = 0; i < cards.length; i++)
                Positioned(left: i * cardStep, top: 0,
                  child: BlackjackCardWidget.face(cards[i], compact: true)),
              for (var i = 0; i < hiddenCount; i++)
                Positioned(left: (cards.length + i) * cardStep, top: 0,
                  child: const BlackjackCardWidget.back(compact: true)),
            ]),
          );
    final dealerNatural = finalTotal == 21 && cards.length == 2 && hiddenCount == 0;
    final totalLabel = dealerNatural
        ? 'Dealer Blackjack!'
        : 'Dealer total: $finalTotal${finalTotal == 21 ? '' : (finalSoft ? ' (soft)' : '')}';
    return SizedBox(
      key: const ValueKey('dealer-felt-area'),
      height: fixedHeight,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const DealerChipTray(),
        const SizedBox(height: 3),
        Text('Dealer', style: TextStyle(color: gold, fontSize: 14)),
        const SizedBox(height: 4),
        SizedBox(height: BlackjackCardWidget.compactHeight, width: 260,
          child: FittedBox(fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter, child: cardRow)),
        // Reserved footer stays centered and does not affect phase geometry.
        SizedBox(height: 20,
          child: Center(child: finalTotal == null
            ? const SizedBox.shrink()
            : Text(totalLabel,
                key: const ValueKey('dealer-final-total'),
                textAlign: TextAlign.center,
                style: TextStyle(color: gold, fontWeight: FontWeight.bold)))),
      ]),
    );
  }
}
