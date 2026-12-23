import 'card.dart';
import 'config.dart';
import 'hand.dart';
import 'rules.dart';
import 'shoe.dart';

enum RoundPhase { notStarted, insuranceDecision, playerTurns, dealerTurn, finished }

class RoundSeat {
  final String seatId;
  final List<PlayerHand> hands;
  int additionalStakeUnits;
  int _handSerial = 1;

  RoundSeat(this.seatId, {this.additionalStakeUnits = 0})
      : hands = [PlayerHand('$seatId-h1')];

  String nextHandId() => '$seatId-h${++_handSerial}';
}

/// Rules-only round. Financial decisions belong to the session coordinator.
class BlackjackRound {
  final RulesConfig config;
  final Shoe shoe;
  final List<RoundSeat> seats;
  final List<PlayingCard> dealerCards = [];
  final List<PlayingCard> _visible = [];
  RoundPhase phase = RoundPhase.notStarted;
  int currentSeatIndex = 0;
  int currentHandIndex = 0;
  bool _discardsCollected = false;

  BlackjackRound(this.shoe, this.seats, {this.config = const RulesConfig()}) {
    config.validate();
    if (seats.isEmpty || seats.length > config.maxSeats ||
        seats.map((s) => s.seatId).toSet().length != seats.length) {
      throw ArgumentError('Invalid or duplicate seats');
    }
    if (seats.any((s) => s.additionalStakeUnits < 0)) {
      throw ArgumentError('Negative additional stake units');
    }
    if (seats.length > 2 && config.decks < 2) {
      throw ArgumentError('Tables with more than two players require at least two decks');
    }
    if (shoe.configuredDecks != null && shoe.configuredDecks != config.decks) {
      throw ArgumentError('Shoe deck count does not match rules configuration');
    }
  }

  List<PlayingCard> get visibleCards => List.unmodifiable(_visible);
  bool get holeCardRevealed => phase == RoundPhase.dealerTurn || phase == RoundPhase.finished;
  List<PlayingCard> get publicDealerCards => dealerCards.isEmpty
      ? []
      : List.unmodifiable(holeCardRevealed ? dealerCards : [dealerCards.first]);
  RoundSeat? get activeSeat => phase == RoundPhase.playerTurns ? seats[currentSeatIndex] : null;
  PlayerHand? get activeHand => phase == RoundPhase.playerTurns
      ? seats[currentSeatIndex].hands[currentHandIndex] : null;
  bool get dealerNatural => dealerCards.length == 2 && evaluateHand(dealerCards).total == 21;

  /// Execute a synchronous round operation atomically, including shoe draws,
  /// hand objects, seat serials, turn indexes and card visibility.
  /// FundedRound combines this with WagerLedger.transaction.
  T transaction<T>(T Function() operation) {
    final phaseBefore = phase;
    final seatIndexBefore = currentSeatIndex;
    final handIndexBefore = currentHandIndex;
    final collectedBefore = _discardsCollected;
    final dealerBefore = List<PlayingCard>.of(dealerCards);
    final visibleBefore = List<PlayingCard>.of(_visible);
    final handsBefore = <RoundSeat, List<PlayerHand>>{
      for (final seat in seats) seat: List<PlayerHand>.of(seat.hands),
    };
    final stakesBefore = <RoundSeat, int>{
      for (final seat in seats) seat: seat.additionalStakeUnits,
    };
    final serialsBefore = <RoundSeat, int>{
      for (final seat in seats) seat: seat._handSerial,
    };
    final cardsBefore = <PlayerHand, List<PlayingCard>>{};
    final flagsBefore = <PlayerHand, (bool, bool, bool)>{};
    for (final seat in seats) {
      for (final hand in seat.hands) {
        cardsBefore[hand] = List<PlayingCard>.of(hand.cards);
        flagsBefore[hand] = (hand.finished, hand.surrendered, hand.doubled);
      }
    }
    try {
      return shoe.transaction(operation);
    } catch (_) {
      phase = phaseBefore;
      currentSeatIndex = seatIndexBefore;
      currentHandIndex = handIndexBefore;
      _discardsCollected = collectedBefore;
      dealerCards..clear()..addAll(dealerBefore);
      _visible..clear()..addAll(visibleBefore);
      for (final seat in seats) {
        seat.hands..clear()..addAll(handsBefore[seat]!);
        seat.additionalStakeUnits = stakesBefore[seat]!;
        seat._handSerial = serialsBefore[seat]!;
      }
      for (final hand in cardsBefore.keys) {
        hand.cards..clear()..addAll(cardsBefore[hand]!);
        final flags = flagsBefore[hand]!;
        hand.finished = flags.$1;
        hand.surrendered = flags.$2;
        hand.doubled = flags.$3;
      }
      rethrow;
    }
  }

  /// Existing rules-only callers retain immediate resolution by default.
  /// Funded sessions opt in so the hole card stays hidden until all players
  /// have made an insurance/even-money decision.
  void start({bool offerInsurance = false}) {
    if (phase != RoundPhase.notStarted) {
      throw StateError('Round already started');
    }
    shoe.ensureAvailable(2 * (seats.length + 1));
    for (var pass = 0; pass < 2; pass++) {
      for (final seat in seats) {
        final card = shoe.draw();
        seat.hands.first.cards.add(card);
        _visible.add(card);
      }
      final card = shoe.draw();
      dealerCards.add(card);
      if (pass == 0) _visible.add(card);
    }
    if (offerInsurance && dealerCards.first.rank == Rank.ace) {
      phase = RoundPhase.insuranceDecision;
      return;
    }
    _resolveOpeningDeal();
  }

  /// Called only after the coordinator has collected all insurance choices.
  void resolveInsuranceDecision() {
    if (phase != RoundPhase.insuranceDecision) {
      throw StateError('No insurance decision pending');
    }
    _resolveOpeningDeal();
  }

  void _resolveOpeningDeal() {
    if (dealerNatural) {
      _revealHole();
      phase = RoundPhase.finished;
    } else {
      phase = RoundPhase.playerTurns;
      _advancePastCompletedHands();
    }
  }

  void _revealHole() {
    if (dealerCards.length >= 2 && !_visible.contains(dealerCards[1])) {
      _visible.add(dealerCards[1]);
    }
  }

  Set<PlayerAction> get allowedActions {
    final hand = activeHand;
    final seat = activeSeat;
    if (hand == null || seat == null) return {};
    return legalActions(hand, handCount: seat.hands.length,
        availableAdditionalStakeUnits: seat.additionalStakeUnits,
        maxHands: config.maxHandsPerSeat);
  }

  void act(String seatId, PlayerAction action) {
    if (phase != RoundPhase.playerTurns || activeSeat?.seatId != seatId) {
      throw StateError("Not this seat's turn");
    }
    if (!allowedActions.contains(action)) throw StateError('Illegal action');
    final seat = activeSeat!;
    final hand = activeHand!;
    final seatBefore = currentSeatIndex;
    final handBefore = currentHandIndex;
    final finishedBefore = hand.finished;
    switch (action) {
      case PlayerAction.hit:
        final card = shoe.draw();
        hand.cards.add(card); _visible.add(card);
        // Split 21s remain optional decisions. A bust always finishes.
        if (hand.value.total > 21 ||
            (hand.value.total == 21 && !hand.isSplitHand)) {
          hand.finished = true;
        }
      case PlayerAction.stand:
        hand.finished = true;
      case PlayerAction.doubleDown:
        final card = shoe.draw();
        seat.additionalStakeUnits--;
        hand.doubled = true;
        hand.cards.add(card); _visible.add(card);
        hand.finished = true;
      case PlayerAction.surrender:
        hand.surrendered = true;
        hand.finished = true;
      case PlayerAction.split:
        final draws = shoe.drawMany(2);
        seat.additionalStakeUnits--;
        final firstCard = hand.cards[0];
        final secondCard = hand.cards[1];
        final first = PlayerHand(hand.id, isSplitHand: true, cards: [firstCard]);
        final second = PlayerHand(seat.nextHandId(), isSplitHand: true, cards: [secondCard]);
        seat.hands[currentHandIndex] = first;
        seat.hands.insert(currentHandIndex + 1, second);
        first.cards.add(draws[0]); _visible.add(draws[0]);
        second.cards.add(draws[1]); _visible.add(draws[1]);
    }
    try {
      _advancePastCompletedHands();
    } catch (_) {
      // Existing rules-only callers retain rollback for non-drawing actions.
      if (action == PlayerAction.stand || action == PlayerAction.surrender) {
        hand.finished = finishedBefore;
        if (action == PlayerAction.surrender) hand.surrendered = false;
        currentSeatIndex = seatBefore;
        currentHandIndex = handBefore;
      }
      rethrow;
    }
  }

  void _advancePastCompletedHands() {
    while (currentSeatIndex < seats.length) {
      final hand = seats[currentSeatIndex].hands[currentHandIndex];
      if (hand.value.total > 21 ||
          (hand.value.total == 21 && !hand.isNatural && !hand.isSplitHand)) {
        hand.finished = true;
      }
      if (!hand.finished) return;
      currentHandIndex++;
      if (currentHandIndex >= seats[currentSeatIndex].hands.length) {
        currentSeatIndex++;
        currentHandIndex = 0;
      }
    }
    // Stage all dealer cards before revealing the hole card or changing phase.
    // A failed draw restores the shoe, including any automatic reshuffle.
    final anyLive = seats.any((s) => s.hands.any((h) => !h.isBust && !h.surrendered));
    final staged = shoe.transaction(() {
      final cards = List<PlayingCard>.of(dealerCards);
      if (anyLive) {
        while (dealerShouldHit(cards, hitSoft17: config.dealerHitsSoft17)) {
          cards.add(shoe.draw());
        }
      }
      return cards;
    });
    _revealHole();
    for (final card in staged.skip(dealerCards.length)) {
      dealerCards.add(card);
      _visible.add(card);
    }
    phase = RoundPhase.finished;
  }

  Map<String, List<HandOutcome>> outcomes() {
    if (phase != RoundPhase.finished) throw StateError('Round not finished');
    return {
      for (final seat in seats)
        seat.seatId: List.unmodifiable(seat.hands.map((h) => compareHand(h, dealerCards)))
    };
  }

  void collectDiscards() {
    if (phase != RoundPhase.finished || _discardsCollected) {
      throw StateError('Can only collect discards once after round finishes');
    }
    shoe.collectDiscards([
      ...dealerCards,
      for (final seat in seats) ...seat.hands.expand((h) => h.cards),
    ]);
    _discardsCollected = true;
  }

  bool shouldReshuffleAtBoundary() =>
      shoe.remaining < seats.length * config.reshuffleThresholdPerSeat;
}
