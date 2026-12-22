import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import 'blackjack_card_widget.dart';

/// Displays only public card faces, plus opaque backs for hidden cards.
/// Hidden ranks and suits are never supplied to the widget.
class BlackjackCardRow extends StatelessWidget {
  const BlackjackCardRow({
    super.key,
    required this.cards,
    this.hiddenCount = 0,
    this.compact = false,
  }) : assert(hiddenCount >= 0);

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
      // Fan cards horizontally instead of wrapping long hands into tall rows.
      const step = 34.0;
      return SizedBox(
        key: const ValueKey('compact-card-fan'),
        width: 56 + (count - 1) * step,
        height: 80,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var index = 0; index < cards.length; index++)
            Positioned(left: index * step,
              child: BlackjackCardWidget.face(cards[index], compact: true)),
          for (var index = 0; index < hiddenCount; index++)
            Positioned(left: (cards.length + index) * step,
              child: const BlackjackCardWidget.back(compact: true)),
        ]),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final card in cards)
          BlackjackCardWidget.face(card),
        for (var index = 0; index < hiddenCount; index++)
          const BlackjackCardWidget.back(),
      ],
    );
  }
}
