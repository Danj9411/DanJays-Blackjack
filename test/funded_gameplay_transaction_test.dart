import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

PoolLedger poolFor(String id) {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join(id, isHuman: true, balanceUnits: 100);
  pool.join('bot', isHuman: false, balanceUnits: 100);
  return pool;
}

void main() {
  test('failed double during dealer execution restores card, stake and wager', () {
    final pool = poolFor('p');
    final shoe = Shoe.ordered([
      c(1, Rank.five), c(2, Rank.two),
      c(3, Rank.six), c(4, Rank.three),
      c(5, Rank.ten),
    ]);
    final seat = RoundSeat('p', additionalStakeUnits: 1);
    final round = BlackjackRound(shoe, [seat]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    final balance = funded.wagers.balances['p'];
    final escrow = funded.wagers.escrow;
    final visible = round.visibleCards.map((card) => card.id).toList();
    final hand = seat.hands.first;
    final handCards = hand.cards.map((card) => card.id).toList();
    expect(() => funded.act('p', PlayerAction.doubleDown), throwsStateError);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.holeCardRevealed, isFalse);
    expect(round.visibleCards.map((card) => card.id), visible);
    expect(hand.cards.map((card) => card.id), handCards);
    expect(hand.doubled, isFalse);
    expect(hand.finished, isFalse);
    expect(seat.additionalStakeUnits, 1);
    expect(funded.wagers.balances['p'], balance);
    expect(funded.wagers.escrow, escrow);
    expect(shoe.remaining, 1);
    expect(shoe.draw().id, 5);
  });

  test('failed last insurance decision restores choice and escrow', () {
    final pool = poolFor('p');
    final shoe = Shoe.ordered([
      c(1, Rank.ace), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.two),
    ]);
    final round = BlackjackRound(shoe, [RoundSeat('p')]);
    final funded = FundedRound(pool, round, {'p': 10});
    funded.start();
    expect(round.phase, RoundPhase.insuranceDecision);
    final balance = funded.wagers.balances['p'];
    final escrow = funded.wagers.escrow;
    final visible = round.visibleCards.map((card) => card.id).toList();
    funded.chooseInsurance('p', InsuranceChoice.insurance);
    expect(round.phase, RoundPhase.playerTurns);
    expect(round.holeCardRevealed, isFalse);
    expect(round.visibleCards.map((card) => card.id), visible);
    expect(funded.insuranceChoices['p'], InsuranceChoice.insurance);
    expect(funded.pendingInsurancePlayers, isEmpty);
    expect(funded.wagers.balances['p'], lessThan(balance!));
    expect(funded.wagers.escrow, isNot(equals(escrow)));
    expect(shoe.remaining, 0);
    // With player-controlled 20, the dealer draw failure occurs on stand.
    expect(() => funded.act('p', PlayerAction.stand), throwsStateError);
    expect(round.phase, RoundPhase.playerTurns);
  });

  test('successful split still commits two funded hands', () {
    final pool = poolFor('p');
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
    expect(round.seats.single.additionalStakeUnits, 0);
  });
}
