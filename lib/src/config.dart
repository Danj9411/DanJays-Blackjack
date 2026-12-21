class RulesConfig {
  final int decks;
  final int maxSeats;
  final int maxHandsPerSeat;
  final int reshuffleThresholdPerSeat;
  final bool dealerHitsSoft17;
  const RulesConfig({
    this.decks = 4,
    this.maxSeats = 7,
    this.maxHandsPerSeat = 4,
    this.reshuffleThresholdPerSeat = 5,
    this.dealerHitsSoft17 = false,
  });
  void validate() {
    if (decks < 1 || maxSeats < 1 || maxSeats > 7 ||
        maxHandsPerSeat < 1 || reshuffleThresholdPerSeat < 0) {
      throw ArgumentError('Invalid rules configuration');
    }
  }
}
