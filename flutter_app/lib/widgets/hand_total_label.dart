import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Keep hand totals readable without describing 21 as merely soft.
/// A split hand is not a natural blackjack even with an ace and ten.
String handTotalLabel(HandView hand) {
  final total = hand.total;
  if (total == null) return '';
  if (total == 21) {
    final natural = hand.cards.length == 2 && !hand.doubled &&
        hand.cards.any((c) => c.rank == Rank.ace) &&
        hand.cards.any((c) => c.rank == Rank.ten ||
            c.rank == Rank.jack || c.rank == Rank.queen || c.rank == Rank.king);
    return natural ? 'BLACKJACK!' : '21!';
  }
  return 'Total: $total${hand.isSoft ? ' (soft)' : ''}';
}
