import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/local/local_table_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default max is five minimum bets and each participant buys in for max', () {
    const settings = LocalTableSettings();
    expect(settings.minimumBetUnits, 5);
    expect(settings.maximumBetUnits, 25);
    final game = LocalGameSession.create(settings: settings);
    expect(game.maximumBetUnits, 25);
    expect(game.session.pool.potUnits, 50);
    expect(game.playerView.viewerBalanceUnits, 3975);
  });

  test('host maximum overrides default and initial equal buy-in follows it', () {
    const settings = LocalTableSettings(minimumBetUnits: 8, maximumBetUnits: 32);
    final game = LocalGameSession.create(settings: settings);
    expect(game.session.pool.potUnits, 64);
    expect(game.session.pool.requiredBuyInUnits(), 32);
  });

  test('omitting maximum follows changed minimum; explicit unlimited is preserved', () {
    expect(const LocalTableSettings(minimumBetUnits: 8).maximumBetUnits, 40);
    expect(const LocalTableSettings(maximumBetUnits: null).maximumBetUnits, isNull);
    expect(() => const LocalTableSettings(minimumBetUnits: 1000).validate(),
      throwsArgumentError);
  });
}
