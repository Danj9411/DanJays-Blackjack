import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/screens/blackjack_table_screen.dart';
import 'package:danjays_blackjack_app/widgets/casino_seating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seats show human, AI and empty places', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: CrescentSeating(aiPresent: true,
        player: CasinoSeat(label: 'Player', kind: 'You', width: 160)),
    ))));
    expect(find.byKey(const ValueKey('casino-seats')), findsOneWidget);
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('Waiting to deal'), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(find.text('You'), findsOneWidget);
  });

  testWidgets('AI occupies its seat before the first bet', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: game.playerView, viewerId: LocalGameSession.playerId)));
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('Waiting to deal'), findsOneWidget);
  });

  testWidgets('other players cards are public after dealing', (tester) async {
    final game = LocalGameSession.create();
    game.betAndDeal(game.minimumBetUnits);
    final view = game.playerView;
    final others = view.seats.where((s) => s.playerId != LocalGameSession.playerId).toList();
    expect(others, isNotEmpty);
    expect(others.first.hands.first.cards, isNotEmpty);
    await tester.pumpWidget(MaterialApp(home: BlackjackTableScreen(
      view: view, viewerId: LocalGameSession.playerId)));
    expect(find.text('AI player'), findsOneWidget);
    expect(find.text('Waiting to deal'), findsNothing);
  });
}
