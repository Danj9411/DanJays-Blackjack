import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('exhausted shoe rejects hit before changing hand or phase', () {
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.five), c(2, Rank.ten),
      c(3, Rank.six), c(4, Rank.seven),
    ]), [RoundSeat('a')]);
    round.start();
    final before = round.activeHand!.cards.map((card) => card.id).toList();
    final visible = round.visibleCards.map((card) => card.id).toList();
    expect(() => round.act('a', PlayerAction.hit), throwsStateError);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.activeHand!.cards.map((card) => card.id), before);
    expect(round.visibleCards.map((card) => card.id), visible);
    expect(round.activeHand!.finished, isFalse);
  });

  test('exhausted shoe rejects double before consuming stake', () {
    final seat = RoundSeat('a', additionalStakeUnits: 1);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.five), c(2, Rank.ten),
      c(3, Rank.six), c(4, Rank.seven),
    ]), [seat]);
    round.start();
    final before = seat.hands.first.cards.map((card) => card.id).toList();
    expect(() => round.act('a', PlayerAction.doubleDown), throwsStateError);
    expect(seat.additionalStakeUnits, 1);
    expect(seat.hands.first.doubled, isFalse);
    expect(seat.hands.first.finished, isFalse);
    expect(seat.hands.first.cards.map((card) => card.id), before);
    expect(round.phase, RoundPhase.playerTurns);
  });
}
