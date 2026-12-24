import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_app/screens/local_table_settings_screen.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocalTablePreferences.current = const LocalTableSettings();
  });
  tearDown(() => LocalTablePreferences.current = const LocalTableSettings());

  test('invalid chip multiples, inverted limits and impossible buy-ins are rejected', () {
    expect(() => const LocalTableSettings(
      minimumBetUnits: 5, smallestChipUnits: 4).validate(), throwsArgumentError);
    expect(() => const LocalTableSettings(
      minimumBetUnits: 8, maximumBetUnits: 4).validate(), throwsArgumentError);
    expect(() => const LocalTableSettings(
      minimumBetUnits: 4, maximumBetUnits: 5, smallestChipUnits: 2).validate(),
      throwsArgumentError);
    expect(() => const LocalTableSettings(
      minimumBetUnits: 2000).validate(), throwsArgumentError);
  });

  test('configured rules apply to a new game and limit wagers', () {
    const settings = LocalTableSettings(
      minimumBetUnits: 8,
      maximumBetUnits: 20,
      smallestChipUnits: 2,
      decks: 2,
      dealerHitsSoft17: true,
    );
    final game = LocalGameSession.create(settings: settings);
    expect(game.minimumBetUnits, 8);
    expect(game.maximumBetUnits, 20);
    expect(game.smallestChipUnits, 2);
    expect(game.session.config.decks, 2);
    expect(game.session.config.dealerHitsSoft17, isTrue);
    expect(() => game.betAndDeal(21), throwsArgumentError);
    expect(() => game.betAndDeal(9), throwsArgumentError);
    expect(game.playerView.dealerCards, isEmpty);
    expect(game.session.submittedBets, isEmpty);
    game.betAndDeal(8);
    expect(game.session.currentRound, isNotNull);
  });

  test('disabled side bets suppress even an AI configured to place one', () {
    final game = LocalGameSession.create();
    game.configureAiBetting(LocalGameSession.aiId,
        mainBetMultiplier: 1, placeSideBet: true);
    game.betAndDeal(game.minimumBetUnits);
    // The funded round, not the cleared proposal map, records accepted stakes.
    expect(game.session.currentRound, isNotNull);
    expect(game.session.currentRound!.sideStakes, isEmpty);
  });

  test('enabled side bets fund an AI configured to place one', () {
    final game = LocalGameSession.create(
      settings: const LocalTableSettings(sideBetsEnabled: true),
    );
    // This legacy configuration path is deterministic; personality presets
    // may choose not to place a side bet on any particular round.
    game.configureAiBetting(LocalGameSession.aiId,
        mainBetMultiplier: 1, placeSideBet: true);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound, isNotNull);
    expect(game.session.currentRound!.sideStakes[LocalGameSession.aiId],
        game.minimumBetUnits);
    expect(game.session.currentRound!.sideStakes.containsKey(LocalGameSession.playerId),
        isFalse);
  });

  test('BasicHero never places side bets even when the table allows them', () {
    final game = LocalGameSession.create(
      settings: const LocalTableSettings(sideBetsEnabled: true),
    );
    game.configureAiPersonality(LocalGameSession.aiId, AiPersonality.basicHero);
    game.betAndDeal(game.minimumBetUnits);
    expect(game.session.currentRound!.sideStakes, isEmpty);
  });

  testWidgets('settings screen saves rules for the next local game', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LocalTableSettingsScreen()));
    expect(find.text('Local Table Settings'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '2.00');
    await tester.enterText(find.byType(TextField).at(1), '10.00');
    await tester.ensureVisible(find.text('Enable Side Bets'));
    await tester.tap(find.text('Enable Side Bets'));
    await tester.ensureVisible(find.text('Save Settings'));
    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();
    expect(LocalTablePreferences.current.minimumBetUnits, 8);
    expect(LocalTablePreferences.current.maximumBetUnits, 40);
    expect(LocalTablePreferences.current.sideBetsEnabled, isTrue);
    expect(LocalGameSession.create().minimumBetUnits, 8);
    expect(LocalGameSession.create().settings.sideBetsEnabled, isTrue);
  });
}
