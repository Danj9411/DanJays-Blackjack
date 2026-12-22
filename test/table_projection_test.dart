import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/table_projection.dart';

PlayingCard c(int id, Rank rank, Suit suit) => PlayingCard(id, rank, suit);

void main() {
  test('before dealing only viewer balance and proposed wagers are exposed', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 200);
    final session = BlackjackSession(pool, Shoe(4));
    session.openBetting(['a', 'b']);
    session.submitBet('a', 5);
    session.submitSideBet('a', 5);
    final view = TableProjection.forPlayer(session, 'a');
    expect(view.phase, SessionPhase.betting);
    expect(view.viewerBalanceUnits, pool.members.first.balanceUnits);
    expect(view.viewerMainBetUnits, 5);
    expect(view.viewerSideBetUnits, 5);
    expect(view.seats, isEmpty);
    expect(view.dealerCards, isEmpty);
    expect(view.availableActions, isEmpty);
    expect(() => TableProjection.forPlayer(session, 'outsider'), throwsArgumentError);
  });

  test('dealer hole stays hidden, and snapshots do not change after reveal', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('p', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.seven, Suit.hearts),
      c(3, Rank.nine, Suit.spades), c(4, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('p')], {'p': 5});
    final before = TableProjection.forPlayer(session, 'p');
    expect(before.dealerCards.length, 1);
    expect(before.dealerCards.single.rank, Rank.seven);
    expect(before.hiddenDealerCardCount, 1);
    expect(before.availableActions, contains(PlayerAction.stand));
    expect(before.seats.single.hands.single.cards.length, 2);
    session.act('p', PlayerAction.stand);
    final after = TableProjection.forPlayer(session, 'p');
    expect(after.hiddenDealerCardCount, 0);
    expect(after.dealerCards.length, 2);
    expect(before.dealerCards.length, 1);
    expect(before.hiddenDealerCardCount, 1);
    expect(before.availableActions, contains(PlayerAction.stand));
    expect(after.availableActions, isEmpty);
  });

  test('other players cannot receive actions for the active seat', () {
    final pool = PoolLedger(minimumBetUnits: 5);
    pool.join('a', isHuman: true, balanceUnits: 100);
    pool.join('b', isHuman: true, balanceUnits: 100);
    final session = BlackjackSession(pool, Shoe.ordered([
      c(1, Rank.ten, Suit.clubs), c(2, Rank.five, Suit.diamonds),
      c(3, Rank.seven, Suit.hearts), c(4, Rank.nine, Suit.spades),
      c(5, Rank.six, Suit.clubs), c(6, Rank.ten, Suit.diamonds),
    ]));
    session.startRound([RoundSeat('a'), RoundSeat('b')], {'a': 5, 'b': 5});
    expect(TableProjection.forPlayer(session, 'a').availableActions, isNotEmpty);
    expect(TableProjection.forPlayer(session, 'b').availableActions, isEmpty);
  });
}
