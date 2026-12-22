import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/side_bets.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

BlackjackRound openingRound({bool winningSide = true}) => BlackjackRound(
    Shoe.ordered([
      c(1, Rank.ten, Suit.hearts),
      c(2, Rank.seven, winningSide ? Suit.hearts : Suit.clubs),
      c(3, Rank.nine, winningSide ? Suit.hearts : Suit.spades),
      c(4, Rank.ten, Suit.clubs),
    ]), [RoundSeat('p')]);

void main() {
  test('losing side bet resolves after opening deal and preserves main escrow', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 1000);
    pool.join('bot', isHuman: false, balanceUnits: 1000);
    final funded = FundedRound(pool, openingRound(winningSide: false), {'p': 5},
        sideStakes: {'p': 5});
    funded.start();
    expect(funded.sideBetWins['p'], isFalse);
    expect(funded.areSideBetsSettled, isTrue);
    expect(funded.wagers.escrow, {'p-h1': 5});
    expect(funded.round.phase, RoundPhase.playerTurns);
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettled, isTrue);
    expect(pool.isBetting, isFalse);
  });

  test('winning side bet pauses before payout if pot would be negative', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 200);
    final funded = FundedRound(pool, openingRound(), {'p': 5},
        sideStakes: {'p': 5});
    funded.start();
    expect(funded.isSideBetSettlementPending, isTrue);
    expect(funded.areSideBetsSettled, isFalse);
    expect(funded.wagers.escrow.length, 2);
    expect(funded.wagers.potUnits, pool.reserveUnits);
    expect(() => funded.act('p', PlayerAction.stand), throwsStateError);
    expect(funded.settlementShortfallUnits, 170);
    expect(funded.settlementContributionPerMemberUnits, 170);
    expect(funded.fundPendingSettlement(), 170);
    expect(funded.areSideBetsSettled, isTrue);
    expect(funded.wagers.potUnits, 0);
    expect(funded.wagers.escrow, {'p-h1': 5});
    expect(funded.round.phase, RoundPhase.playerTurns);
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    expect(funded.fundPendingSettlement(), 5);
    expect(funded.isSettled, isTrue);
    expect(pool.potUnits, 0);
    expect(pool.needsReplenishment, isTrue);
  });

  test('invalid side stake is rejected before starting a round', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final funded = FundedRound(pool, openingRound(), {'p': 5},
        sideStakes: {'p': 4}, sideBetRule: ThreeCardCombinationSideBet());
    expect(() => funded.start(), throwsArgumentError);
    expect(pool.isBetting, isFalse);
    expect(funded.round.phase, RoundPhase.notStarted);
  });
}
