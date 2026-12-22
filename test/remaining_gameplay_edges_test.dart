import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

PoolLedger fundedPool() {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('p', isHuman: true, balanceUnits: 100);
  pool.join('bot', isHuman: false, balanceUnits: 100);
  return pool;
}

void main() {
  test('split hands can win and lose independently with conserved funds', () {
    final pool = fundedPool();
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.seven),
      c(3, Rank.eight), c(4, Rank.ten),
      c(5, Rank.ten), c(6, Rank.two),
    ]), [RoundSeat('p', additionalStakeUnits: 1)]);
    final funded = FundedRound(pool, round, {'p': 5});
    final total = pool.potUnits + pool.members.fold<int>(0, (s, m) => s + m.balanceUnits);
    funded.start();
    funded.act('p', PlayerAction.split);
    expect(funded.wagers.escrow, {'p-h1': 5, 'p-h2': 5});
    funded.act('p', PlayerAction.stand);
    funded.act('p', PlayerAction.stand);
    expect(round.outcomes()['p'], [HandOutcome.win, HandOutcome.loss]);
    expect(funded.isSettled, isTrue);
    expect(pool.members.first.balanceUnits, 90);
    expect(pool.potUnits, 20);
    expect(pool.potUnits + pool.members.fold<int>(0, (s, m) => s + m.balanceUnits), total);
  });

  test('double after split increases only selected hand stake', () {
    final pool = fundedPool();
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.seven),
      c(3, Rank.eight), c(4, Rank.ten),
      c(5, Rank.three), c(6, Rank.ten),
      c(7, Rank.ten),
    ]), [RoundSeat('p', additionalStakeUnits: 2)]);
    final funded = FundedRound(pool, round, {'p': 5});
    funded.start();
    funded.act('p', PlayerAction.split);
    expect(round.allowedActions, contains(PlayerAction.doubleDown));
    funded.act('p', PlayerAction.doubleDown);
    expect(round.seats.single.hands.first.doubled, isTrue);
    expect(funded.wagers.escrow, {'p-h1': 10, 'p-h2': 5});
    funded.act('p', PlayerAction.stand);
    expect(round.outcomes()['p'], [HandOutcome.win, HandOutcome.win]);
    expect(funded.isSettled, isTrue);
    expect(pool.members.first.balanceUnits, 105);
    expect(pool.potUnits, 5);
  });

  test('insurance win offsets main loss against dealer natural', () {
    final pool = fundedPool();
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.king),
    ]));
    session.startRound([RoundSeat('p')], {'p': 10});
    expect(session.phase, SessionPhase.insuranceDecision);
    session.chooseInsurance('p', InsuranceChoice.insurance);
    expect(session.phase, SessionPhase.roundSettled);
    expect(session.currentRound!.round.outcomes()['p'], [HandOutcome.loss]);
    expect(pool.members.first.balanceUnits, 90);
    expect(pool.potUnits, 20);
  });

  test('insurance loss is charged when dealer has no blackjack', () {
    final pool = fundedPool();
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ace),
      c(3, Rank.nine), c(4, Rank.six),
    ]));
    session.startRound([RoundSeat('p')], {'p': 10});
    session.chooseInsurance('p', InsuranceChoice.insurance);
    expect(session.phase, SessionPhase.playerTurns);
    session.act('p', PlayerAction.stand);
    expect(session.phase, SessionPhase.roundSettled);
    expect(pool.members.first.balanceUnits, 95);
    expect(pool.potUnits, 15);
  });

  test('even money pays 1:1 when both player and dealer have natural', () {
    final pool = fundedPool();
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ace), c(2, Rank.ace),
      c(3, Rank.king), c(4, Rank.queen),
    ]));
    session.startRound([RoundSeat('p')], {'p': 10});
    expect(session.phase, SessionPhase.insuranceDecision);
    session.chooseInsurance('p', InsuranceChoice.evenMoney);
    expect(session.phase, SessionPhase.roundSettled);
    expect(pool.members.first.balanceUnits, 100);
    expect(pool.potUnits, 10);
  });
}
