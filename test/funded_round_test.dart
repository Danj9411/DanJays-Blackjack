import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('stand automatically settles wager and returns money to pool', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.nine), c(4, Rank.ten),
    ]), [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    expect(pool.isBetting, isTrue);
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(pool.members.single.balanceUnits, 95);
    expect(pool.potUnits, 5);
  });

  test('unfunded double rejected without changing hand or escrow', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 15);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.five), c(2, Rank.seven),
      c(3, Rank.six), c(4, Rank.ten), c(5, Rank.two),
    ]), [RoundSeat('p', additionalStakeUnits: 1)]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    final before = round.activeHand!.cards.length;
    expect(() => funded.act('p', PlayerAction.doubleDown), throwsStateError);
    expect(round.activeHand!.cards.length, before);
    expect(funded.wagers.escrow['p-h1'], 5);
  });

  test('double automatically increases wager and settles', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.five), c(2, Rank.seven),
      c(3, Rank.six), c(4, Rank.ten), c(5, Rank.ten),
    ]), [RoundSeat('p', additionalStakeUnits: 1)]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    funded.act('p', PlayerAction.doubleDown);
    expect(funded.isSettled, isTrue);
    expect(round.seats.single.hands.single.doubled, isTrue);
    expect(pool.members.first.balanceUnits, 100);
    expect(pool.potUnits, 10);
  });
}
