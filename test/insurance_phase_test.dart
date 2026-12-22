import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('dealer natural remains hidden until insurance is chosen', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.king),
    ]), [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 10});
    funded.start();
    expect(round.phase, RoundPhase.insuranceDecision);
    expect(round.publicDealerCards.length, 1);
    expect(round.holeCardRevealed, isFalse);
    expect(funded.pendingInsurancePlayers, {'p'});
    expect(funded.isSettled, isFalse);
    expect(() => funded.act('p', PlayerAction.stand), throwsStateError);
    funded.chooseInsurance('p', InsuranceChoice.insurance);
    expect(round.phase, RoundPhase.finished);
    expect(round.publicDealerCards.length, 2);
    expect(funded.isSettled, isTrue);
    expect(pool.members.single.balanceUnits, 90);
    expect(pool.isBetting, isFalse);
  });

  test('two players must both decide before dealer reveals hole', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.ace),
      c(4, Rank.eight), c(5, Rank.seven), c(6, Rank.king),
    ]), [RoundSeat('a'), RoundSeat('b')]);
    final funded = FundedRound(pool, round, {'a': 10, 'b': 10});
    funded.start();
    funded.chooseInsurance('a', InsuranceChoice.none);
    expect(round.phase, RoundPhase.insuranceDecision);
    expect(funded.pendingInsurancePlayers, {'b'});
    expect(() => funded.chooseInsurance('a', InsuranceChoice.none), throwsStateError);
    funded.chooseInsurance('b', InsuranceChoice.insurance);
    expect(funded.isSettled, isTrue);
    expect(round.phase, RoundPhase.finished);
  });

  test('even money is paid on natural against dealer Ace', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ace), c(2, Rank.ace),
      c(3, Rank.king), c(4, Rank.queen),
    ]), [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    funded.chooseInsurance('p', InsuranceChoice.evenMoney);
    expect(funded.isSettled, isTrue);
    expect(pool.members.single.balanceUnits, 95);
    expect(pool.potUnits, 5);
  });

  test('no dealer Ace skips insurance phase', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.seven),
      c(3, Rank.nine), c(4, Rank.ten),
    ]), [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    expect(funded.isInsuranceDecision, isFalse);
    expect(round.phase, RoundPhase.playerTurns);
    expect(() => funded.chooseInsurance('p', InsuranceChoice.none), throwsStateError);
  });
}
