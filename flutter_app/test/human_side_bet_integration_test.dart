import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('human main and side stakes are funded together', () {
    final game = LocalGameSession.create(
      settings: const LocalTableSettings(sideBetsEnabled: true));
    game.betAndDeal(5, sideBetUnits: 5);
    expect(game.session.currentRound!.stakes[LocalGameSession.playerId], 5);
    expect(game.session.currentRound!.sideStakes[LocalGameSession.playerId], 5);
  });

  test('disabled and unaffordable side stakes are rejected before betting', () {
    final disabled = LocalGameSession.create();
    expect(() => disabled.betAndDeal(5, sideBetUnits: 5), throwsArgumentError);
    expect(disabled.session.submittedBets, isEmpty);
    final enabled = LocalGameSession.create(
      settings: const LocalTableSettings(sideBetsEnabled: true));
    expect(() => enabled.betAndDeal(3995, sideBetUnits: 10), throwsArgumentError);
    expect(() => enabled.betAndDeal(5, sideBetUnits: 1), throwsArgumentError);
    expect(enabled.session.submittedBets, isEmpty);
  });

  testWidgets('side wager target uses existing chips and deals both wagers', (tester) async {
    final game = LocalGameSession.create(
      settings: const LocalTableSettings(sideBetsEnabled: true));
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    expect(find.byKey(const ValueKey('bet-target-main')), findsOneWidget);
    expect(find.byKey(const ValueKey('bet-target-side')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.ensureVisible(find.byKey(const ValueKey('chip-4')));
    await tester.tap(find.byKey(const ValueKey('chip-4')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('bet-target-side')));
    await tester.tap(find.byKey(const ValueKey('bet-target-side')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('chip-1')));
    await tester.tap(find.byKey(const ValueKey('chip-1')));
    await tester.ensureVisible(find.byKey(const ValueKey('chip-4')));
    await tester.tap(find.byKey(const ValueKey('chip-4')));
    await tester.pump();
    expect(find.text('Current Bet: \$1.25'), findsOneWidget);
    expect(find.text('Side Bet: \$1.25'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('place-bet-and-deal')));
    await tester.tap(find.byKey(const ValueKey('place-bet-and-deal')));
    await tester.pump();
    expect(game.session.currentRound!.sideStakes[LocalGameSession.playerId], 5);
  });
}
