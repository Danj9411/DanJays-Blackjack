import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// Settings for newly created local games. Monetary values use quarter units.
/// No setting changes an already-running session.
class LocalTableSettings {
  const LocalTableSettings({
    this.minimumBetUnits = 5,
    int? maximumBetUnits = -1,
    this.smallestChipUnits = 1,
    this.decks = 4,
    this.dealerHitsSoft17 = false,
  }) : maximumBetUnits = maximumBetUnits == -1
          ? minimumBetUnits * 5 : maximumBetUnits;

  final int minimumBetUnits;
  /// Null explicitly means no maximum; omitted means five times minimum.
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
    // Local bankrolls begin at 4000 quarter-units. Preserve enough after
    // the first equal buy-in for at least one minimum wager.
    final initialBuyIn = maximumBetUnits ?? minimumBetUnits * 2;
    if (initialBuyIn + minimumBetUnits > 4000) {
      throw ArgumentError('Buy-in and minimum wager exceed the local starting bankroll.');
    }
    RulesConfig(decks: decks, dealerHitsSoft17: dealerHitsSoft17).validate();
  }
}

/// In-memory preferences for this app run. Persistence can be added later.
abstract final class LocalTablePreferences {
  static LocalTableSettings current = const LocalTableSettings();
}
