import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocalTablePreferences.current = const LocalTableSettings();
  });

  test('saved table settings survive a simulated restart', () async {
    const settings = LocalTableSettings(
      minimumBetUnits: 10,
      maximumBetUnits: 50,
      smallestChipUnits: 2,
      decks: 6,
      dealerHitsSoft17: true,
      sideBetsEnabled: true,
    );
    await LocalTablePreferences.save(settings);
    LocalTablePreferences.current = const LocalTableSettings();
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.minimumBetUnits, 10);
    expect(LocalTablePreferences.current.maximumBetUnits, 50);
    expect(LocalTablePreferences.current.smallestChipUnits, 2);
    expect(LocalTablePreferences.current.decks, 6);
    expect(LocalTablePreferences.current.dealerHitsSoft17, isTrue);
    expect(LocalTablePreferences.current.sideBetsEnabled, isTrue);
  });

  test('unlimited maximum remains unlimited after reload', () async {
    await LocalTablePreferences.save(const LocalTableSettings(maximumBetUnits: null));
    LocalTablePreferences.current = const LocalTableSettings();
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.maximumBetUnits, isNull);
    expect(LocalTablePreferences.current.sideBetsEnabled, isFalse);
  });

  test('missing preferences load defaults', () async {
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.minimumBetUnits, 5);
    expect(LocalTablePreferences.current.maximumBetUnits, 25);
    expect(LocalTablePreferences.current.sideBetsEnabled, isFalse);
  });

  test('old saved settings without side-bet key migrate to disabled', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setBool('host_settings_v1_saved', true);
    await prefs.setInt('host_settings_v1_min', 10);
    await prefs.setInt('host_settings_v1_chip', 2);
    await prefs.setInt('host_settings_v1_decks', 4);
    await prefs.setBool('host_settings_v1_soft17', true);
    await prefs.setBool('host_settings_v1_unlimited', false);
    await prefs.setInt('host_settings_v1_max', 50);
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.minimumBetUnits, 10);
    expect(LocalTablePreferences.current.sideBetsEnabled, isFalse);
  });

  test('invalid stored settings fall back to defaults', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setBool('host_settings_v1_saved', true);
    await prefs.setInt('host_settings_v1_min', -100);
    await prefs.setInt('host_settings_v1_chip', 1);
    await prefs.setInt('host_settings_v1_decks', 4);
    await prefs.setBool('host_settings_v1_soft17', false);
    await prefs.setBool('host_settings_v1_unlimited', false);
    await prefs.setInt('host_settings_v1_max', 25);
    await prefs.setBool('host_settings_v1_side_bets', true);
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.minimumBetUnits, 5);
    expect(LocalTablePreferences.current.maximumBetUnits, 25);
    expect(LocalTablePreferences.current.sideBetsEnabled, isFalse);
  });
}
