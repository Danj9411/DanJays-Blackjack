import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings for newly created local games. Monetary values use quarter units.
/// No setting changes an already-running session.
class LocalTableSettings {
  const LocalTableSettings({
    this.minimumBetUnits = 5,
    int? maximumBetUnits = -1,
    this.smallestChipUnits = 1,
    this.decks = 4,
    this.dealerHitsSoft17 = false,
    this.sideBetsEnabled = false,
  }) : maximumBetUnits = maximumBetUnits == -1
          ? minimumBetUnits * 5 : maximumBetUnits;

  final int minimumBetUnits;
  /// Null explicitly means no maximum; omitted means five times minimum.
  final int? maximumBetUnits;
  final int smallestChipUnits;
  final int decks;
  final bool dealerHitsSoft17;
  /// Side bets are opt-in until their complete table UI is available.
  final bool sideBetsEnabled;

  void validate() {
    if (smallestChipUnits <= 0 || minimumBetUnits <= 0 ||
        minimumBetUnits % smallestChipUnits != 0 ||
        (maximumBetUnits != null &&
            (maximumBetUnits! < minimumBetUnits ||
                maximumBetUnits! % smallestChipUnits != 0))) {
      throw ArgumentError('Bet limits must be positive chip multiples; maximum must be at least minimum.');
    }
    final initialBuyIn = maximumBetUnits ?? minimumBetUnits * 2;
    if (initialBuyIn + minimumBetUnits > 4000) {
      throw ArgumentError('Buy-in and minimum wager exceed the local starting bankroll.');
    }
    RulesConfig(decks: decks, dealerHitsSoft17: dealerHitsSoft17).validate();
  }
}

/// Preferences are intentionally separate from wallets and gameplay ledgers.
/// Only small, non-sensitive table settings belong in shared_preferences.
abstract final class LocalTablePreferences {
  static const _prefix = 'host_settings_v1_';
  static LocalTableSettings current = const LocalTableSettings();

  static Future<void> load() async {
    final prefs = SharedPreferencesAsync();
    try {
      final saved = await prefs.getBool('${_prefix}saved') ?? false;
      if (!saved) {
        current = const LocalTableSettings();
        return;
      }
      final min = await prefs.getInt('${_prefix}min');
      final chip = await prefs.getInt('${_prefix}chip');
      final decks = await prefs.getInt('${_prefix}decks');
      final soft17 = await prefs.getBool('${_prefix}soft17');
      final unlimited = await prefs.getBool('${_prefix}unlimited');
      final max = await prefs.getInt('${_prefix}max');
      // Older saved preferences have no side-bet key; migrate as disabled.
      final sideBets = await prefs.getBool('${_prefix}side_bets') ?? false;
      if (min == null || chip == null || decks == null || soft17 == null ||
          unlimited == null || (!unlimited && max == null)) {
        throw const FormatException('Incomplete host settings');
      }
      final candidate = LocalTableSettings(
        minimumBetUnits: min,
        maximumBetUnits: unlimited ? null : max,
        smallestChipUnits: chip,
        decks: decks,
        dealerHitsSoft17: soft17,
        sideBetsEnabled: sideBets,
      );
      candidate.validate();
      current = candidate;
    } catch (_) {
      // Corrupt or incompatible preferences must never block app startup.
      current = const LocalTableSettings();
    }
  }

  static Future<void> save(LocalTableSettings settings) async {
    settings.validate();
    final prefs = SharedPreferencesAsync();
    // Mark incomplete while writing; mark complete only after all fields save.
    await prefs.setBool('${_prefix}saved', false);
    await prefs.setInt('${_prefix}min', settings.minimumBetUnits);
    await prefs.setInt('${_prefix}chip', settings.smallestChipUnits);
    await prefs.setInt('${_prefix}decks', settings.decks);
    await prefs.setBool('${_prefix}soft17', settings.dealerHitsSoft17);
    await prefs.setBool('${_prefix}unlimited', settings.maximumBetUnits == null);
    await prefs.setInt('${_prefix}max', settings.maximumBetUnits ?? 0);
    await prefs.setBool('${_prefix}side_bets', settings.sideBetsEnabled);
    await prefs.setBool('${_prefix}saved', true);
    current = settings;
  }
}
