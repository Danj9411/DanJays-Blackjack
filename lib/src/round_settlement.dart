import 'round.dart';
import 'rules.dart';
import 'wager_ledger.dart';

/// First end-to-end settlement bridge. Multi-hand and multi-seat settlement
/// require a batch transaction and are intentionally rejected for now.
class RoundSettlement {
  static int settleSingleHand(BlackjackRound round, WagerLedger wagers) {
    if (round.phase != RoundPhase.finished) {
      throw StateError('Cannot settle an unfinished round');
    }
    if (round.seats.length != 1 || round.seats.single.hands.length != 1) {
      throw StateError('Use batch settlement for multiple hands or seats');
    }
    final seat = round.seats.single;
    final hand = seat.hands.single;
    final handKey = hand.id;
    if (wagers.escrow.length != 1 || !wagers.escrow.containsKey(handKey)) {
      throw StateError('Expected exactly one escrowed hand');
    }
    final outcome = round.outcomes()[seat.seatId]!.single;
    final wagerOutcome = switch (outcome) {
      HandOutcome.blackjack => WagerOutcome.blackjack,
      HandOutcome.win => WagerOutcome.win,
      HandOutcome.loss => WagerOutcome.loss,
      HandOutcome.push => WagerOutcome.push,
      HandOutcome.surrender => WagerOutcome.surrender,
    };
    return wagers.settle(seat.seatId, handKey, wagerOutcome);
  }
}
