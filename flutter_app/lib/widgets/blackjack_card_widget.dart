import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playing_cards/playing_cards.dart' as deck;

/// Standard playing-card artwork, kept separate from game logic. Every
/// visible card maps to one of the 52 faces in the playing_cards renderer.
/// Hidden dealer cards are rendered as backs without passing a card face.
class BlackjackCardWidget extends StatelessWidget {
  const BlackjackCardWidget.face(CardFace card, {super.key, this.compact = false})
      : face = card, faceDown = false;
  const BlackjackCardWidget.back({super.key, this.compact = false})
      : face = null, faceDown = true;

  final CardFace? face;
  final bool faceDown;
  final bool compact;

  static const double compactWidth = 64;
  static const double compactHeight = 92;
  static const double cornerRadius = 3;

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

  static deck.Suit deckSuit(Suit suit) => switch (suit) {
        Suit.clubs => deck.Suit.clubs,
        Suit.diamonds => deck.Suit.diamonds,
        Suit.hearts => deck.Suit.hearts,
        Suit.spades => deck.Suit.spades,
      };

  static deck.CardValue deckValue(Rank rank) => switch (rank) {
        Rank.two => deck.CardValue.two,
        Rank.three => deck.CardValue.three,
        Rank.four => deck.CardValue.four,
        Rank.five => deck.CardValue.five,
        Rank.six => deck.CardValue.six,
        Rank.seven => deck.CardValue.seven,
        Rank.eight => deck.CardValue.eight,
        Rank.nine => deck.CardValue.nine,
        Rank.ten => deck.CardValue.ten,
        Rank.jack => deck.CardValue.jack,
        Rank.queen => deck.CardValue.queen,
        Rank.king => deck.CardValue.king,
        Rank.ace => deck.CardValue.ace,
      };

  @override
  Widget build(BuildContext context) {
    final card = face;
    final label = faceDown ? 'Face-down card'
        : '${card!.rank.name} of ${card.suit.name}';
    final renderedCard = deck.PlayingCard(
      faceDown ? deck.Suit.spades : deckSuit(card!.suit),
      faceDown ? deck.CardValue.ace : deckValue(card!.rank),
    );
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          width: compact ? compactWidth : 76,
          height: compact ? compactHeight : 108,
          child: deck.PlayingCardView(
            card: renderedCard,
            showBack: faceDown,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(cornerRadius),
            ),
          ),
        ),
      ),
    );
  }
}
