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
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: compact ? 6 : 10,
      runSpacing: 8,
      children: [
        for (final card in cards)
          BlackjackCardWidget.face(card, compact: compact),
        for (var index = 0; index < hiddenCount; index++)
          BlackjackCardWidget.back(compact: compact),
      ],
    );
  }
}
