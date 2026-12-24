import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_app/widgets/table_status_panel.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('initial table clearly identifies betting phase', (tester) async {
    final game = LocalGameSession.create();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TableStatusPanel(view: game.playerView))));
    expect(find.text('ROUND 1 • Place your bet'), findsOneWidget);
    expect(find.byKey(const ValueKey('main-wager')), findsNothing);
  });

  test('status labels cover active and settled rounds without inventing results', () {
    expect(TableStatusPanel.phaseLabel(SessionPhase.roundActive), 'Round in progress');
    expect(TableStatusPanel.phaseLabel(SessionPhase.roundSettled), 'Round settled');
  });
}
