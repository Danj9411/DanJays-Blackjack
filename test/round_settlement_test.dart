import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard card(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('real stand win pays bankroll from shared pool', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p1', isHuman: true, balanceUnits: 100);
    final wagers = pool.beginBetting();
    wagers.place('p1', 'p1-h1', 5);
    final round = BlackjackRound(Shoe.ordered([
      card(1, Rank.ten), card(2, Rank.seven),
      card(3, Rank.nine), card(4, Rank.ten),
    ]), [RoundSeat('p1')]);
    round.start();
    round.act('p1', PlayerAction.stand);
    expect(round.phase, RoundPhase.finished);
    expect(RoundSettlement.settleSingleHand(round, wagers), 10);
    pool.finishBetting(wagers);
    expect(pool.members.single.balanceUnits, 95);
    expect(pool.potUnits, 5);
  });

  test('dealer natural settles player loss automatically', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p1', isHuman: true, balanceUnits: 100);
    final wagers = pool.beginBetting();
    wagers.place('p1', 'p1-h1', 5);
    final round = BlackjackRound(Shoe.ordered([
      card(1, Rank.ten), card(2, Rank.ace),
      card(3, Rank.nine), card(4, Rank.king),
    ]), [RoundSeat('p1')]);
    round.start();
    expect(round.phase, RoundPhase.finished);
    expect(RoundSettlement.settleSingleHand(round, wagers), 0);
    pool.finishBetting(wagers);
    expect(pool.members.single.balanceUnits, 85);
    expect(pool.potUnits, 15);
  });

  test('unfinished round cannot settle or mutate escrow', () {
    final wagers = WagerLedger(balances: {'p1': 100}, potUnits: 50);
    wagers.place('p1', 'p1-h1', 5);
    final round = BlackjackRound(Shoe.ordered([
      card(1, Rank.ten), card(2, Rank.seven),
      card(3, Rank.nine), card(4, Rank.ten),
    ]), [RoundSeat('p1')]);
    round.start();
    expect(() => RoundSettlement.settleSingleHand(round, wagers), throwsStateError);
    expect(wagers.escrow['p1-h1'], 5);
  });
}
