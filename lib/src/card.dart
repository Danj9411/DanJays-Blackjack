enum Suit { clubs, diamonds, hearts, spades }
enum Rank { two, three, four, five, six, seven, eight, nine, ten, jack, queen, king, ace }

/// Each physical card has a unique id across the shoe.
class PlayingCard {
  final int id;
  final Rank rank;
  final Suit suit;
  const PlayingCard(this.id, this.rank, this.suit);

  int get value => rank == Rank.ace ? 11 : (rank.index < 9 ? rank.index + 2 : 10);
  @override
  String toString() => '${rank.name} of ${suit.name}';
}
