import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import 'blackjack_card_widget.dart';

/// Shows only public card faces, plus opaque backs for hidden cards.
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
      // Natural, shallow diagonal overlap. Keep the traditional card face
      // intact and expose its center rather than moving the rank to a corner.
      const stepX = 42.0;
      const stepY = 3.0;
      return SizedBox(
        key: const ValueKey('compact-card-fan'),
        width: 56 + (count - 1) * stepX,
        height: 80 + (count - 1) * stepY,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var index = 0; index < cards.length; index++)
            Positioned(left: index * stepX, top: index * stepY,
              child: BlackjackCardWidget.face(cards[index], compact: true)),
          for (var index = 0; index < hiddenCount; index++)
            Positioned(left: (cards.length + index) * stepX,
              top: (cards.length + index) * stepY,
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
