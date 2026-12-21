import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('split funds second hand and settles both without manual wager calls', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    pool.join('bot', isHuman: false, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.seven),
      c(3, Rank.eight), c(4, Rank.ten),
      c(5, Rank.two), c(6, Rank.three),
    ]), [RoundSeat('p', additionalStakeUnits: 1)]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    funded.act('p', PlayerAction.split);
    expect(round.seats.single.hands.length, 2);
    expect(funded.wagers.escrow.keys.toSet(), {'p-h1', 'p-h2'});
    expect(funded.wagers.balances['p'], 80);
    funded.act('p', PlayerAction.stand);
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(pool.members.first.balanceUnits, 80);
    expect(pool.potUnits, 30);
  });
}
