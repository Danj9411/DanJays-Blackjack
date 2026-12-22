import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Indexed playing cards with suit pips. The corner indices remain visible
/// when cards overlap, and hidden dealer cards never receive face data.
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

  static int pipCount(Rank rank) => switch (rank) {
        Rank.two => 2, Rank.three => 3, Rank.four => 4,
        Rank.five => 5, Rank.six => 6, Rank.seven => 7,
        Rank.eight => 8, Rank.nine => 9, Rank.ten => 10,
        _ => 0,
      };

  /// Normalized positions for a simplified, symmetrical pip arrangement.
  static List<Offset> pipPositions(int count) {
    if (count == 0) return const [];
    final result = <Offset>[];
    final rows = count <= 4 ? 2 : count <= 6 ? 3 : count <= 8 ? 4 : 5;
    final pairs = count ~/ 2;
    for (var i = 0; i < pairs; i++) {
      final y = (i % rows + 1) / (rows + 1);
      result.add(Offset(0.32, y));
      result.add(Offset(0.68, y));
    }
    if (count.isOdd) result.add(const Offset(0.5, 0.5));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final card = face;
    final hidden = faceDown;
    final red = card != null &&
        (card.suit == Suit.hearts || card.suit == Suit.diamonds);
    final ink = red ? const Color(0xFFB3262E) : const Color(0xFF161616);
    final label = hidden ? 'Face-down card'
        : '${card!.rank.name} of ${card.suit.name}';
    final w = compact ? 56.0 : 76.0;
    final h = compact ? 80.0 : 108.0;
    final indexSize = compact ? 11.0 : 14.0;
    final suit = hidden ? '' : suitSymbol(card!.suit);
    final rank = hidden ? '' : rankLabel(card!.rank);
    final pips = hidden ? const <Offset>[] : pipPositions(pipCount(card!.rank));
    Widget index() => Column(mainAxisSize: MainAxisSize.min, children: [
      Text(rank, style: TextStyle(fontSize: indexSize,
        height: 1, fontWeight: FontWeight.bold, color: ink)),
      Text(suit, style: TextStyle(fontSize: indexSize, height: 1, color: ink)),
    ]);

    return Semantics(label: label, child: ExcludeSemantics(
      child: Container(
        width: w, height: h,
        decoration: BoxDecoration(
          color: hidden ? const Color(0xFF163B63) : const Color(0xFFFFFCF5),
          border: Border.all(color: CasinoPalette.classicGreen.accent, width: 1.5),
          borderRadius: BorderRadius.circular(7),
        ),
        child: hidden
          ? Icon(Icons.style, size: compact ? 25 : 36,
              color: CasinoPalette.classicGreen.accent)
          : Stack(children: [
              Positioned(top: 4, left: 4, child: index()),
              Positioned(bottom: 4, right: 4,
                child: RotatedBox(quarterTurns: 2, child: index())),
              if (card!.rank == Rank.ace ||
                  card.rank == Rank.jack || card.rank == Rank.queen ||
                  card.rank == Rank.king)
                Center(child: Text(card.rank == Rank.ace ? suit : rank,
                  style: TextStyle(fontSize: compact ? 27 : 39,
                    fontWeight: FontWeight.bold, color: ink)))
              else
                for (final pip in pips)
                  Positioned(left: pip.dx * (w - 18) + 2,
                    top: pip.dy * (h - 34) + 10,
                    child: Text(suit, style: TextStyle(
                      fontSize: compact ? 11 : 15, color: ink))),
            ]),
      ),
    ));
  }
}
