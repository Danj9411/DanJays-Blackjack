import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/local_game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('controls follow the table and remain reachable in short windows', (tester) async {
    await tester.binding.setSurfaceSize(const Size(910, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    await tester.pumpAndSettle();
    final chip = find.byKey(const ValueKey('chip-1'));
    final bet = find.byKey(const ValueKey('current-bet'));
    final deal = find.text('Place Bet & Deal');
    expect(chip, findsOneWidget);
    expect(bet, findsOneWidget);
    expect(deal, findsOneWidget);
    expect(tester.getCenter(chip).dx, lessThan(tester.getCenter(deal).dx));
    expect(tester.getCenter(bet).dx, greaterThan(tester.getCenter(chip).dx));
    await tester.ensureVisible(deal);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(deal).dy, lessThan(500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('limits remain centered and bankroll belongs to window bar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(910, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: LocalGameScreen(game: game)));
    final min = find.text('TABLE MIN \$1.25');
    final max = find.text('TABLE MAX NO LIMIT');
    final bankroll = find.byKey(const ValueKey('player-bankroll'));
    expect(min, findsOneWidget);
    expect(max, findsOneWidget);
    expect(bankroll, findsOneWidget);
    final limitsMid = (tester.getCenter(min).dx + tester.getCenter(max).dx) / 2;
    expect((limitsMid - 455).abs(), lessThan(30));
    expect(tester.getCenter(bankroll).dy, lessThan(tester.getCenter(min).dy));
    expect(tester.getCenter(bankroll).dx, greaterThan(tester.getCenter(max).dx));
    expect(tester.takeException(), isNull);
  });
}
