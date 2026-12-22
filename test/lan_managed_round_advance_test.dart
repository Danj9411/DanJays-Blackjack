import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('managed LAN host closes a settled round and opens betting once', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.six, Suit.spades), c(4, Rank.ten, Suit.diamonds),
      c(5, Rank.ten, Suit.hearts), c(6, Rank.seven, Suit.clubs),
    ]));
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final managed = await LanManagedSessionHost.start(session);
    addTearDown(managed.close);
    session.act('alice', PlayerAction.stand);
    expect(session.phase, SessionPhase.roundSettled);
    managed.ticker.tick();
    expect(session.completedRounds, 1);
    expect(session.isBettingOpen, isTrue);
    expect(session.bettingPlayers, ['alice']);
    managed.ticker.tick();
    expect(session.completedRounds, 1);
  });

  test('managed LAN host does not open betting below required reserve', () async {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('alice', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.nine, Suit.spades), c(4, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('alice')], {'alice': 5});
    final managed = await LanManagedSessionHost.start(session);
    addTearDown(managed.close);
    session.act('alice', PlayerAction.stand);
    expect(pool.needsReplenishment, isTrue);
    final pot = pool.potUnits;
    managed.ticker.tick();
    expect(session.completedRounds, 1);
    expect(session.isBettingOpen, isFalse);
    expect(pool.potUnits, pot);
    managed.ticker.tick();
    expect(session.completedRounds, 1);
  });
}
