import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('dealer Ace without natural resumes normal play after declining', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.six),
      c(5, Rank.ten),
    ]), [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    expect(round.phase, RoundPhase.insuranceDecision);
    funded.chooseInsurance('p', InsuranceChoice.none);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.publicDealerCards.length, 1);
    funded.act('p', PlayerAction.stand);
    expect(round.phase, RoundPhase.finished);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
  });
}
