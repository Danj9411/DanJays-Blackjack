import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('initial deal refuses insufficient cards without changing hands', () {
    final shoe = Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.five), c(3, Rank.eight),
    ]);
    final round = BlackjackRound(shoe, [RoundSeat('p1')]);
    expect(() => round.start(), throwsStateError);
    expect(round.phase, RoundPhase.notStarted);
    expect(round.seats.first.hands.first.cards, isEmpty);
    expect(round.dealerCards, isEmpty);
    expect(shoe.remaining, 3);
  });

  test('split refuses one remaining card without changing hand or stake', () {
    final shoe = Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.five),
      c(3, Rank.eight), c(4, Rank.nine),
      c(5, Rank.three),
    ]);
    final seat = RoundSeat('p1', additionalStakeUnits: 1);
    final round = BlackjackRound(shoe, [seat]);
    round.start();
    expect(round.allowedActions, contains(PlayerAction.split));
    expect(() => round.act('p1', PlayerAction.split), throwsStateError);
    expect(seat.hands.length, 1);
    expect(seat.hands.first.cards.map((card) => card.id), [1, 3]);
    expect(seat.additionalStakeUnits, 1);
    expect(shoe.remaining, 1);
  });

  test('double refuses empty shoe without consuming additional stake', () {
    final shoe = Shoe.ordered([
      c(1, Rank.five), c(2, Rank.six),
      c(3, Rank.seven), c(4, Rank.eight),
    ]);
    final seat = RoundSeat('p1', additionalStakeUnits: 1);
    final round = BlackjackRound(shoe, [seat]);
    round.start();
    expect(round.allowedActions, contains(PlayerAction.doubleDown));
    expect(() => round.act('p1', PlayerAction.doubleDown), throwsStateError);
    expect(seat.additionalStakeUnits, 1);
    expect(seat.hands.first.doubled, isFalse);
    expect(seat.hands.first.cards.length, 2);
    expect(round.phase, RoundPhase.playerTurns);
  });
}
