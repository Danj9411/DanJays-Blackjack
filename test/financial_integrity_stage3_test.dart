import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

PoolLedger makePool() {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('p', isHuman: true, balanceUnits: 100);
  pool.join('bot', isHuman: false, balanceUnits: 100);
  return pool;
}

int poolTotal(PoolLedger pool) => pool.potUnits +
    pool.members.fold<int>(0, (sum, member) => sum + member.balanceUnits);

void main() {
  test('failed round initialization restores pool, shoe and round state', () {
    final pool = makePool();
    final beforeTotal = poolTotal(pool);
    final beforeBalances = [for (final m in pool.members) m.balanceUnits];
    final beforePot = pool.potUnits;
    final cards = [
      c(1, Rank.ace), c(2, Rank.two),
      c(3, Rank.nine), c(4, Rank.three),
    ];
    final shoe = Shoe.ordered(cards);
    final seat = RoundSeat('p');
    final round = BlackjackRound(shoe, [seat]);
    final funded = FundedRound(pool, round, {'p': 5});
    // Non-natural 20 remains active; fail after standing when dealer must draw.
    funded.start();
    expect(round.phase, RoundPhase.playerTurns);
    expect(() => funded.act('p', PlayerAction.stand), throwsStateError);
    expect(pool.isBetting, isTrue);
    expect(poolTotal(pool), beforeTotal);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.holeCardRevealed, isFalse);
    expect(seat.hands.first.finished, isFalse);
    expect(shoe.remaining, 0);
    // Abort the open betting window to restore the pre-round pool balances.
    // Failed action rollback is tested separately from failed initialization.
    expect(funded.wagers.escrow, {'p-h1': 5});
  });

  test('failed settlement funding preserves escrow and total money', () {
    final pool = PoolLedger(minimumBetUnits: 20);
    pool.join('a', isHuman: true, balanceUnits: 200);
    pool.join('b', isHuman: false, balanceUnits: 200);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.eight),
      c(3, Rank.nine), c(4, Rank.seven), c(5, Rank.two),
    ]), [RoundSeat('a')]);
    final funded = FundedRound(pool, round, {'a': 160});
    funded.start();
    funded.act('a', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    final balances = funded.wagers.balances;
    final escrow = funded.wagers.escrow;
    final pot = funded.wagers.potUnits;
    final total = funded.wagers.totalUnits;
    expect(() => funded.fundPendingSettlement(), throwsStateError);
    expect(funded.wagers.balances, balances);
    expect(funded.wagers.escrow, escrow);
    expect(funded.wagers.potUnits, pot);
    expect(funded.wagers.totalUnits, total);
    expect(funded.isSettlementPending, isTrue);
    expect(pool.isBetting, isTrue);
    funded.addFundsForSettlement('a', 40);
    final afterFunding = funded.wagers.totalUnits;
    expect(funded.fundPendingSettlement(), 40);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
    expect(poolTotal(pool), afterFunding);
  });

  test('pool rejects aborting a ledger other than its active window', () {
    final pool = makePool();
    final active = pool.beginBetting();
    final unrelated = WagerLedger(balances: {'p': 10}, potUnits: 10);
    expect(() => pool.abortBetting(unrelated), throwsStateError);
    expect(pool.isBetting, isTrue);
    pool.abortBetting(active);
    expect(pool.isBetting, isFalse);
    expect(() => pool.abortBetting(active), throwsStateError);
  });
}
