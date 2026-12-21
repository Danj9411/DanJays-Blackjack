import 'round.dart';
import 'rules.dart';
import 'wager_ledger.dart';

/// Maps completed blackjack hands into one atomic financial settlement.
class RoundSettlement {
  static List<WagerResult> resultsForRound(BlackjackRound round) {
    if (round.phase != RoundPhase.finished) {
      throw StateError('Cannot settle an unfinished round');
    }
    final outcomes = round.outcomes();
    final results = <WagerResult>[];
    for (final seat in round.seats) {
      final seatOutcomes = outcomes[seat.seatId]!;
      for (var i = 0; i < seat.hands.length; i++) {
        final outcome = switch (seatOutcomes[i]) {
          HandOutcome.blackjack => WagerOutcome.blackjack,
          HandOutcome.win => WagerOutcome.win,
          HandOutcome.loss => WagerOutcome.loss,
          HandOutcome.push => WagerOutcome.push,
          HandOutcome.surrender => WagerOutcome.surrender,
        };
        results.add(WagerResult(seat.seatId, seat.hands[i].id, outcome));
      }
    }
    return List.unmodifiable(results);
  }

  static Map<String, int> settleRound(BlackjackRound round, WagerLedger wagers) =>
      wagers.settleBatch(resultsForRound(round));

  /// Retained for existing callers; refuses multiple seats/hands.
  static int settleSingleHand(BlackjackRound round, WagerLedger wagers) {
    if (round.seats.length != 1 || round.seats.single.hands.length != 1) {
      throw StateError('Use settleRound for multiple hands or seats');
    }
    return settleRound(round, wagers).values.single;
  }
}
