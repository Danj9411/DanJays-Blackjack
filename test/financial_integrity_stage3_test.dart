import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/side_bets.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

class _FailingSideBetRule extends SideBetRule {
  @override
  String get id => 'forcedFailure';
  @override
  int get profitMultiplier => 1;
  @override
  bool wins(List<PlayingCard> playerOpeningCards, PlayingCard dealerUpcard) {
    throw StateError('Simulated side-bet evaluation failure');
  }
}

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
      c(3, Rank.king), c(4, Rank.three),
    ];
    final shoe = Shoe.ordered(cards);
    final seat = RoundSeat('p');
    final round = BlackjackRound(shoe, [seat]);
    final funded = FundedRound(pool, round, {'p': 5},
      sideStakes: {'p': 5}, sideBetRule: _FailingSideBetRule());
    // Fail during side-bet evaluation after dealing, so the entire start
    // transaction must restore the shoe, pool, hands and dealer.
    expect(() => funded.start(), throwsStateError);
    expect(pool.isBetting, isFalse);
    expect(pool.potUnits, beforePot);
    expect([for (final m in pool.members) m.balanceUnits], beforeBalances);
    expect(poolTotal(pool), beforeTotal);
    expect(round.phase, RoundPhase.notStarted);
    expect(round.dealerCards, isEmpty);
    expect(round.visibleCards, isEmpty);
    expect(seat.hands.first.cards, isEmpty);
    expect(shoe.remaining, 4);
    expect(() => funded.wagers, throwsStateError);
    expect(shoe.drawMany(4).map((card) => card.id).toList(), [1, 2, 3, 4]);
    final newWindow = pool.beginBetting();
    expect(pool.isBetting, isTrue);
    pool.abortBetting(newWindow);
    expect(pool.isBetting, isFalse);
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
