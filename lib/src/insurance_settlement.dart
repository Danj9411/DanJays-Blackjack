import 'card.dart';
import 'round.dart';
import 'rules.dart';
import 'wager_ledger.dart';

enum InsuranceChoice { none, insurance, evenMoney }

/// Insurance is a separate escrowed wager. Even money is a replacement
/// payout on a natural blackjack, never an additional insurance wager.
class InsuranceSettlement {
  static String insuranceKey(String playerId) => '$playerId:insurance';

  static bool getOffersInsurance(BlackjackRound round) =>
      round.dealerCards.isNotEmpty && round.dealerCards.first.rank == Rank.ace;

  /// Call during an insurance decision window after the initial deal.
  /// Insurance is capped at half the original main wager, rounded down.
  static void choose(BlackjackRound round, WagerLedger wagers,
      String playerId, InsuranceChoice choice, int mainStakeUnits) {
    if (!getOffersInsurance(round)) {
      throw StateError('Dealer must show an Ace');
    }
    final seats = round.seats.where((s) => s.seatId == playerId);
    if (seats.length != 1 || mainStakeUnits <= 0 ||
        wagers.escrow[seats.single.hands.first.id] != mainStakeUnits) {
      throw ArgumentError('Invalid main wager');
    }
    if (choice == InsuranceChoice.evenMoney) {
      if (!seats.single.hands.first.isNatural) {
        throw StateError('Even money requires natural blackjack');
      }
    } else if (choice == InsuranceChoice.insurance) {
      final stake = mainStakeUnits ~/ 2;
      if (stake < 1) throw StateError('Main wager too small for insurance');
      wagers.place(playerId, insuranceKey(playerId), stake);
    }
  }

  static List<WagerResult> resultsForRound(BlackjackRound round,
      WagerLedger wagers, Map<String, InsuranceChoice> choices) {
    if (round.phase != RoundPhase.finished) {
      throw StateError('Round not finished');
    }
    if (choices.keys.any((id) => !round.seats.any((s) => s.seatId == id))) {
      throw ArgumentError('Unknown insurance participant');
    }
    final results = <WagerResult>[];
    final outcomes = round.outcomes();
    for (final seat in round.seats) {
      final choice = choices[seat.seatId] ?? InsuranceChoice.none;
      if (choice != InsuranceChoice.none && !getOffersInsurance(round)) {
        throw StateError('Insurance not offered');
      }
      if (choice == InsuranceChoice.evenMoney &&
          !seat.hands.first.isNatural) {
        throw StateError('Even money requires natural blackjack');
      }
      for (var i = 0; i < seat.hands.length; i++) {
        final outcome = outcomes[seat.seatId]![i];
        final wagerOutcome = choice == InsuranceChoice.evenMoney && i == 0
            ? WagerOutcome.evenMoney
            : switch (outcome) {
                HandOutcome.blackjack => WagerOutcome.blackjack,
                HandOutcome.win => WagerOutcome.win,
                HandOutcome.loss => WagerOutcome.loss,
                HandOutcome.push => WagerOutcome.push,
                HandOutcome.surrender => WagerOutcome.surrender,
              };
        results.add(WagerResult(seat.seatId, seat.hands[i].id, wagerOutcome));
      }
      if (choice == InsuranceChoice.insurance) {
        final key = insuranceKey(seat.seatId);
        if (!wagers.escrow.containsKey(key)) {
          throw StateError('Missing insurance escrow');
        }
        results.add(WagerResult(seat.seatId, key,
            round.dealerNatural ? WagerOutcome.insuranceWin
                                : WagerOutcome.insuranceLoss));
      } else if (wagers.escrow.containsKey(insuranceKey(seat.seatId))) {
        throw StateError('Unexpected insurance escrow');
      }
    }
    return List.unmodifiable(results);
  }

  /// Caller supplies recorded choices, which must match previously escrowed
  /// insurance bets. Settlement is atomic with every main-hand result.
  static Map<String, int> settleRound(BlackjackRound round,
      WagerLedger wagers, Map<String, InsuranceChoice> choices) =>
      wagers.settleBatch(resultsForRound(round, wagers, choices));
}
