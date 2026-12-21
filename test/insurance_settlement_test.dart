import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('insurance pays 2:1 profit when dealer has natural', () {
    final wagers = WagerLedger(balances: {'p': 100}, potUnits: 100);
    wagers.place('p', 'p-h1', 10);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.king),
    ]), [RoundSeat('p')]);
    round.start();
    InsuranceSettlement.choose(round, wagers, 'p', InsuranceChoice.insurance, 10);
    final before = wagers.totalUnits;
    final paid = InsuranceSettlement.settleRound(round, wagers,
        {'p': InsuranceChoice.insurance});
    expect(paid['p-h1'], 0);
    expect(paid['p:insurance'], 15);
    expect(wagers.balances['p'], 100);
    expect(wagers.totalUnits, before);
  });

  test('even money pays 1:1 on natural against dealer Ace', () {
    final wagers = WagerLedger(balances: {'p': 100}, potUnits: 100);
    wagers.place('p', 'p-h1', 10);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ace), c(2, Rank.ace),
      c(3, Rank.king), c(4, Rank.queen),
    ]), [RoundSeat('p')]);
    round.start();
    InsuranceSettlement.choose(round, wagers, 'p', InsuranceChoice.evenMoney, 10);
    final paid = InsuranceSettlement.settleRound(round, wagers,
        {'p': InsuranceChoice.evenMoney});
    expect(paid['p-h1'], 20);
    expect(wagers.balances['p'], 110);
    expect(wagers.escrow, isEmpty);
  });

  test('insurance cannot be purchased without dealer Ace', () {
    final wagers = WagerLedger(balances: {'p': 100}, potUnits: 100);
    wagers.place('p', 'p-h1', 10);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.nine), c(4, Rank.ten),
    ]), [RoundSeat('p')]);
    round.start();
    expect(() => InsuranceSettlement.choose(round, wagers, 'p',
        InsuranceChoice.insurance, 10), throwsStateError);
    expect(wagers.escrow.length, 1);
  });

  test('even money requires player natural blackjack', () {
    final wagers = WagerLedger(balances: {'p': 100}, potUnits: 100);
    wagers.place('p', 'p-h1', 10);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.king),
    ]), [RoundSeat('p')]);
    round.start();
    expect(() => InsuranceSettlement.choose(round, wagers, 'p',
        InsuranceChoice.evenMoney, 10), throwsStateError);
  });
}
