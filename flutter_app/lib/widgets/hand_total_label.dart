import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Distinguishes a true natural blackjack from any other 21, including splits.
String handTotalLabel(HandView hand) {
  final total = hand.total;
  if (total == null) return '';
  if (total == 21) return hand.isNatural ? 'BLACKJACK!' : '21!';
  return 'Total: $total${hand.isSoft ? ' (soft)' : ''}';
}
