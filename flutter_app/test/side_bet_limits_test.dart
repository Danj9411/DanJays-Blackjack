import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:danjays_blackjack_app/theme/casino_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocalTablePreferences.current = const LocalTableSettings();
  });

  test('side limits may differ from main limits, including a smaller minimum', () {
    const settings = LocalTableSettings(
      minimumBetUnits: 5, maximumBetUnits: 25,
      sideBetsEnabled: true, sideMinimumBetUnits: 1,
      sideMaximumBetUnits: 4,
    );
    settings.validate();
    final game = LocalGameSession.create(settings: settings);
    expect(game.session.sideMinimumBetUnits, 1);
    expect(game.session.sideMaximumBetUnits, 4);
    game.betAndDeal(5, sideBetUnits: 1);
    expect(game.session.currentRound!.sideStakes[LocalGameSession.playerId], 1);
  });

  test('side wagers above separate maximum or below minimum are rejected', () {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true, sideMinimumBetUnits: 2,
      sideMaximumBetUnits: 4,
    ));
    expect(() => game.betAndDeal(5, sideBetUnits: 1), throwsArgumentError);
    expect(() => game.betAndDeal(5, sideBetUnits: 5), throwsArgumentError);
    expect(game.session.submittedBets, isEmpty);
    game.betAndDeal(5, sideBetUnits: 2);
    expect(game.session.currentRound!.sideStakes[LocalGameSession.playerId], 2);
  });

  test('AI side bets follow the separate side minimum', () {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true, sideMinimumBetUnits: 2,
      sideMaximumBetUnits: 4,
    ));
    game.configureAiBetting(LocalGameSession.aiId,
        mainBetMultiplier: 1, placeSideBet: true);
    game.betAndDeal(5);
    expect(game.session.currentRound!.sideStakes[LocalGameSession.aiId], 2);
  });

  test('side limits validate chip multiples and ordering', () {
    expect(() => const LocalTableSettings(
      sideMinimumBetUnits: 1, sideMaximumBetUnits: 4,
      smallestChipUnits: 2, minimumBetUnits: 6,
    ).validate(), throwsArgumentError);
    expect(() => const LocalTableSettings(
      sideMinimumBetUnits: 5, sideMaximumBetUnits: 4,
    ).validate(), throwsArgumentError);
  });

  test('side limits persist independently and old defaults inherit main limits', () async {
    await LocalTablePreferences.save(const LocalTableSettings(
      minimumBetUnits: 8, maximumBetUnits: 40,
      sideBetsEnabled: true, sideMinimumBetUnits: 2,
      sideMaximumBetUnits: null,
    ));
    LocalTablePreferences.current = const LocalTableSettings();
    await LocalTablePreferences.load();
    expect(LocalTablePreferences.current.minimumBetUnits, 8);
    expect(LocalTablePreferences.current.sideMinimumBetUnits, 2);
    expect(LocalTablePreferences.current.sideMaximumBetUnits, isNull);
    const legacy = LocalTableSettings(minimumBetUnits: 8, maximumBetUnits: 40);
    expect(legacy.sideMinimumBetUnits, 8);
    expect(legacy.sideMaximumBetUnits, 40);
  });

  testWidgets('betting targets use casino gold and felt colors', (tester) async {
    final game = LocalGameSession.create(settings: const LocalTableSettings(
      sideBetsEnabled: true,
    ));
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final main = tester.widget<ChoiceChip>(find.byKey(const ValueKey('bet-target-main')));
    final side = tester.widget<ChoiceChip>(find.byKey(const ValueKey('bet-target-side')));
    expect(main.selected, isTrue);
    expect(main.selectedColor, CasinoPalette.classicGreen.accent);
    expect(side.backgroundColor, const Color(0xFF123526));
    expect(side.showCheckmark, isFalse);
  });
}
