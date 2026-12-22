import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Settings for newly created local games. Monetary values use quarter units.
/// No setting changes an already-running session.
class LocalTableSettings {
  const LocalTableSettings({
    this.minimumBetUnits = 5,
    this.maximumBetUnits,
    this.smallestChipUnits = 1,
    this.decks = 4,
    this.dealerHitsSoft17 = false,
  });

  final int minimumBetUnits;
  final int? maximumBetUnits;
  final int smallestChipUnits;
  final int decks;
  final bool dealerHitsSoft17;

  void validate() {
    if (smallestChipUnits <= 0 || minimumBetUnits <= 0 ||
        minimumBetUnits % smallestChipUnits != 0 ||
        (maximumBetUnits != null &&
            (maximumBetUnits! < minimumBetUnits ||
                maximumBetUnits! % smallestChipUnits != 0))) {
      throw ArgumentError('Bet limits must be positive chip multiples; maximum must be at least minimum.');
    }
    // Local games currently give each participant 4000 quarter-units.
    // Their first buy-in is twice the minimum, leaving room for a wager.
    if (minimumBetUnits > 1333) {
      throw ArgumentError('Minimum bet is too large for the local starting bankroll.');
    }
    RulesConfig(decks: decks, dealerHitsSoft17: dealerHitsSoft17).validate();
  }
}

/// In-memory preferences for this app run. Persistence can be added later.
abstract final class LocalTablePreferences {
  static LocalTableSettings current = const LocalTableSettings();
}
