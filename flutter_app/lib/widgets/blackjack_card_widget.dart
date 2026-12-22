import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Displays a public card face or an opaque card back.
/// Only [CardFace] is accepted; hidden cards have no face data.
class BlackjackCardWidget extends StatelessWidget {
  const BlackjackCardWidget.face(CardFace card, {super.key, this.compact = false})
      : face = card, faceDown = false;

  const BlackjackCardWidget.back({super.key, this.compact = false})
      : face = null, faceDown = true;

  final CardFace? face;
  final bool faceDown;
  final bool compact;

  static String rankLabel(Rank rank) => switch (rank) {
        Rank.two => '2', Rank.three => '3', Rank.four => '4',
        Rank.five => '5', Rank.six => '6', Rank.seven => '7',
        Rank.eight => '8', Rank.nine => '9', Rank.ten => '10',
        Rank.jack => 'J', Rank.queen => 'Q', Rank.king => 'K',
        Rank.ace => 'A',
      };

  static String suitSymbol(Suit suit) => switch (suit) {
        Suit.clubs => '♣', Suit.diamonds => '♦',
        Suit.hearts => '♥', Suit.spades => '♠',
      };

  @override
  Widget build(BuildContext context) {
    final card = face;
    final hidden = faceDown;
    final ink = card != null &&
            (card.suit == Suit.hearts || card.suit == Suit.diamonds)
        ? const Color(0xFFB3262E)
        : const Color(0xFF161616);
    final label = hidden ? 'Face-down card'
        : '${card!.rank.name} of ${card.suit.name}';

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Container(
          width: compact ? 56 : 76,
          height: compact ? 80 : 108,
          alignment: compact ? Alignment.topLeft : Alignment.center,
          decoration: BoxDecoration(
            color: hidden ? const Color(0xFF163B63) : const Color(0xFFFFFCF5),
            border: Border.all(color: CasinoPalette.classicGreen.accent,
              width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: hidden
              ? Icon(Icons.style,
                  size: compact ? 25 : 36,
                  color: CasinoPalette.classicGreen.accent)
              : Padding(
                  padding: EdgeInsets.only(left: compact ? 5 : 0,
                    top: compact ? 5 : 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: compact
                        ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(rankLabel(card!.rank),
                        style: TextStyle(fontSize: compact ? 17 : 28,
                          fontWeight: FontWeight.bold, color: ink)),
                      Text(suitSymbol(card.suit),
                        style: TextStyle(fontSize: compact ? 16 : 30,
                          color: ink)),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
