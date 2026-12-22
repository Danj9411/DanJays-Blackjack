import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import 'blackjack_card_widget.dart';

/// Only public faces are passed here. Dealer hole cards remain opaque backs.
class BlackjackCardRow extends StatelessWidget {
  const BlackjackCardRow({super.key, required this.cards,
    this.hiddenCount = 0, this.compact = false}) : assert(hiddenCount >= 0);
  final List<CardFace> cards;
  final int hiddenCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty && hiddenCount == 0) {
      return const Text('No cards dealt');
    }
    final count = cards.length + hiddenCount;
    if (compact) {
      // Each successive card moves slightly right and substantially UP
      // toward the dealer. The first card stays nearest the betting circle.
      // The fan grows vertically rather than consuming split-hand width.
      const stepX = 18.0;
      const stepY = 20.0;
      return SizedBox(
        key: const ValueKey('compact-card-fan'),
        width: 56 + (count - 1) * stepX,
        height: 80 + (count - 1) * stepY,
        child: Stack(children: [
          for (var index = 0; index < cards.length; index++)
            Positioned(left: index * stepX,
              top: (count - 1 - index) * stepY,
              child: BlackjackCardWidget.face(cards[index], compact: true)),
          for (var index = 0; index < hiddenCount; index++)
            Positioned(left: (cards.length + index) * stepX,
              top: (hiddenCount - 1 - index) * stepY,
              child: const BlackjackCardWidget.back(compact: true)),
        ]),
      );
    }
    return Wrap(alignment: WrapAlignment.center,
      spacing: 10, runSpacing: 8,
      children: [
        for (final card in cards) BlackjackCardWidget.face(card),
        for (var index = 0; index < hiddenCount; index++)
          const BlackjackCardWidget.back(),
      ],
    );
  }
}
