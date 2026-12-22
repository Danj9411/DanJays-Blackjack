import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.clubs);

PoolLedger pool() {
  final p = PoolLedger(minimumBetUnits: 5);
  p.join('a', isHuman: true, balanceUnits: 100);
  p.join('b', isHuman: false, balanceUnits: 100);
  return p;
}

void main() {
  test('committed betting, action and settlement events have ordered sequences', () {
    final session = BlackjackSession(pool(), Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.ten), c(3, Rank.nine),
      c(4, Rank.seven), c(5, Rank.seven), c(6, Rank.eight),
    ]));
    session.openBetting(['a', 'b']);
    session.submitBet('a', 5);
    session.submitBet('b', 5);
    session.markReady('a');
    session.markReady('b');
    session.act('a', PlayerAction.stand);
    session.act('b', PlayerAction.stand);
    session.completeRound();
    expect(session.events.map((e) => e.type).toList(), [
      SessionEventType.bettingOpened,
      SessionEventType.betSubmitted,
      SessionEventType.betSubmitted,
      SessionEventType.playerReady,
      SessionEventType.playerReady,
      SessionEventType.roundStarted,
      SessionEventType.playerActionAccepted,
      SessionEventType.playerActionAccepted,
      SessionEventType.settlementCompleted,
      SessionEventType.roundClosed,
    ]);
    expect(session.events.map((e) => e.sequence).toList(),
        List.generate(session.events.length, (i) => i + 1));
    expect(session.eventsAfter(6).map((e) => e.sequence), [7, 8, 9, 10]);
    expect(() => session.events.clear(), throwsUnsupportedError);
    expect(session.events[1].amountUnits, 5);
    expect(session.events.last.roundNumber, 1);
  });

  test('rejected readiness emits no acceptance; expiration emits one event', () {
    var now = DateTime.utc(2026, 1, 1);
    final session = BlackjackSession(pool(), Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine), c(3, Rank.seven),
      c(4, Rank.eight), c(5, Rank.two),
    ]), clock: () => now);
    session.openBetting(['a', 'b'], timeout: const Duration(seconds: 5));
    session.submitBet('a', 5);
    session.submitBet('b', 5);
    session.markReady('a');
    final before = session.events.length;
    expect(() => session.markReady('b'), throwsStateError);
    expect(session.events.length, before);
    expect(session.readyPlayers, {'a'});
    now = now.add(const Duration(seconds: 5));
    expect(session.expireBetting(), isTrue);
    expect(session.expireBetting(), isFalse);
    expect(session.events.last.type, SessionEventType.bettingExpired);
    expect(session.events.where((e) => e.type == SessionEventType.bettingExpired),
        hasLength(1));
    expect(session.events.where((e) => e.type == SessionEventType.roundStarted),
        isEmpty);
  });

  test('pending settlement emits once, then completion and close', () {
    final p = PoolLedger(minimumBetUnits: 20);
    p.join('a', isHuman: true, balanceUnits: 200);
    p.join('b', isHuman: false, balanceUnits: 200);
    final session = BlackjackSession(p, Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.eight),
      c(3, Rank.nine), c(4, Rank.seven), c(5, Rank.two),
    ]));
    session.startRound([RoundSeat('a')], {'a': 100});
    session.act('a', PlayerAction.stand);
    expect(session.phase, SessionPhase.settlementPending);
    session.observeRoundStatus();
    expect(session.events.where((e) => e.type == SessionEventType.settlementPending),
        hasLength(1));
    expect(session.fundPendingSettlement(), 10);
    session.completeRound();
    expect(session.events.where((e) => e.type == SessionEventType.settlementCompleted),
        hasLength(1));
    expect(session.events.last.type, SessionEventType.roundClosed);
  });
}
