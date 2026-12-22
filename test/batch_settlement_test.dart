import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('two players settle together with real dealer outcomes', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final initial = pool.potUnits +
        pool.members.fold<int>(0, (sum, m) => sum + m.balanceUnits);
    final bets = pool.beginBetting();
    bets.place('a', 'a-h1', 5);
    bets.place('b', 'b-h1', 5);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.five), c(3, Rank.nine),
      c(4, Rank.nine), c(5, Rank.six), c(6, Rank.eight),
    ]), [RoundSeat('a'), RoundSeat('b')]);
    round.start();
    round.act('a', PlayerAction.stand);
    round.act('b', PlayerAction.stand);
    expect(round.phase, RoundPhase.finished);
    final payouts = RoundSettlement.settleRound(round, bets);
    expect(payouts['a-h1'], 10); // 19 beats dealer 17.
    expect(payouts['b-h1'], 0); // 11 loses to dealer 17.
    pool.finishBetting(bets);
    expect(pool.potUnits, 20);
    expect(pool.potUnits +
        pool.members.fold<int>(0, (sum, m) => sum + m.balanceUnits), initial);
  });

  test('batch rejects insufficient pool without paying anyone', () {
    final ledger = WagerLedger(balances: {'a': 20, 'b': 20}, potUnits: 0);
    ledger.place('a', 'a-h1', 10);
    ledger.place('b', 'b-h1', 10);
    final before = ledger.totalUnits;
    expect(() => ledger.settleBatch([
      const WagerResult('a', 'a-h1', WagerOutcome.win),
      const WagerResult('b', 'b-h1', WagerOutcome.win),
    ]), throwsStateError);
    expect(ledger.escrow.length, 2);
    expect(ledger.balances['a'], 10);
    expect(ledger.balances['b'], 10);
    expect(ledger.totalUnits, before);
  });

  test('missing and duplicate hands reject without partial mutation', () {
    final ledger = WagerLedger(balances: {'a': 20, 'b': 20}, potUnits: 20);
    ledger.place('a', 'a-h1', 5);
    ledger.place('b', 'b-h1', 5);
    expect(() => ledger.settleBatch([
      const WagerResult('a', 'a-h1', WagerOutcome.loss),
    ]), throwsStateError);
    expect(() => ledger.settleBatch([
      const WagerResult('a', 'a-h1', WagerOutcome.loss),
      const WagerResult('a', 'a-h1', WagerOutcome.loss),
    ]), throwsArgumentError);
    expect(ledger.escrow.length, 2);
    expect(ledger.potUnits, 20);
  });
}
