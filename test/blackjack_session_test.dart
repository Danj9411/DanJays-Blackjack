import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

PoolLedger makePool() {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('p', isHuman: true, balanceUnits: 100);
  pool.join('bot', isHuman: false, balanceUnits: 100);
  return pool;
}

void main() {
  test('settled round releases cards and starts another round', () {
    final cards = [
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven), c(4, Rank.eight),
      c(5, Rank.ten), c(6, Rank.nine), c(7, Rank.seven), c(8, Rank.eight),
    ];
    final shoe = Shoe.ordered(cards);
    // Disable boundary reshuffling to preserve deterministic second-round order.
    final session = BlackjackSession(makePool(), shoe,
        config: const RulesConfig(reshuffleThresholdPerSeat: 0));
    final first = session.startRound([RoundSeat('p')], {'p': 5});
    expect(first.round.phase, RoundPhase.playerTurns);
    expect(() => session.startRound([RoundSeat('p')], {'p': 5}), throwsStateError);
    expect(() => session.completeRound(), throwsStateError);
    first.act('p', PlayerAction.stand);
    expect(first.isSettled, isTrue);
    session.completeRound();
    expect(session.currentRound, isNull);
    expect(session.completedRounds, 1);
    expect(shoe.remaining, 4);
    expect(shoe.discarded, 4);
    final second = session.startRound([RoundSeat('p')], {'p': 5});
    expect(second.round.phase, RoundPhase.playerTurns);
    second.act('p', PlayerAction.stand);
    expect(second.isSettled, isTrue);
    session.completeRound();
    expect(session.completedRounds, 2);
    expect(shoe.remaining, 0);
    expect(shoe.discarded, 8);
    expect(shoe.drawMany(8).map((card) => card.id).toSet(),
        {1, 2, 3, 4, 5, 6, 7, 8});
  });

  test('boundary reshuffle returns all cards without duplicating identities', () {
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven), c(4, Rank.eight),
      c(5, Rank.ten), c(6, Rank.nine), c(7, Rank.seven), c(8, Rank.eight),
    ]);
    final session = BlackjackSession(makePool(), shoe);
    final funded = session.startRound([RoundSeat('p')], {'p': 5});
    funded.act('p', PlayerAction.stand);
    session.completeRound();
    // Four undealt cards are below the default five-per-seat threshold.
    expect(shoe.remaining, 8);
    expect(shoe.discarded, 0);
    expect(shoe.drawMany(8).map((card) => card.id).toSet(),
        {1, 2, 3, 4, 5, 6, 7, 8});
  });

  test('failed start does not occupy the session or consume cards', () {
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven), c(4, Rank.eight),
    ]);
    final session = BlackjackSession(makePool(), shoe);
    expect(() => session.startRound([RoundSeat('p')], {'p': 1000}), throwsStateError);
    expect(session.currentRound, isNull);
    expect(session.completedRounds, 0);
    expect(session.pool.isBetting, isFalse);
    expect(shoe.remaining, 4);
    final funded = session.startRound([RoundSeat('p')], {'p': 5});
    funded.act('p', PlayerAction.stand);
    session.completeRound();
    expect(session.completedRounds, 1);
  });

  test('completion is blocked while settlement contributions are pending', () {
    final pool = PoolLedger(minimumBetUnits: 20);
    pool.join('p', isHuman: true, balanceUnits: 200);
    pool.join('bot', isHuman: false, balanceUnits: 200);
    final shoe = Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.eight),
      c(3, Rank.nine), c(4, Rank.seven), c(5, Rank.two),
    ]);
    final session = BlackjackSession(pool, shoe);
    final funded = session.startRound([RoundSeat('p')], {'p': 100});
    funded.act('p', PlayerAction.stand);
    expect(funded.isSettlementPending, isTrue);
    expect(() => session.completeRound(), throwsStateError);
    expect(session.currentRound, same(funded));
    expect(shoe.discarded, 0);
    expect(session.completedRounds, 0);
    expect(funded.fundPendingSettlement(), 10);
    session.completeRound();
    expect(session.currentRound, isNull);
    expect(session.completedRounds, 1);
  });
}
