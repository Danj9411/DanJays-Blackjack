import 'package:material_ui/material_ui.dart';

import '../layout/table_layout.dart';
import '../theme/casino_theme.dart';

/// Empty table shell. No cards, bankrolls or pot amounts are invented here.
/// Future steps will populate this screen from backend-provided state.
class BlackjackTableScreen extends StatelessWidget {
  const BlackjackTableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;

    Widget area(String heading, String message) => Container(
          width: double.infinity,
          padding: EdgeInsets.all(layout.contentPadding),
          decoration: BoxDecoration(
            color: const Color(0xFF0C3022),
            border: Border.all(color: gold),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(heading, style: TextStyle(color: gold, fontSize: 20)),
              SizedBox(height: layout.controlSpacing),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(
        title: const Text('Local Blackjack Table'),
        backgroundColor: CasinoPalette.classicGreen.tableBackground,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.contentPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  area('Dealer', 'No cards dealt'),
                  SizedBox(height: layout.controlSpacing),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 24,
                    runSpacing: 8,
                    children: const [
                      Text('Shared Pot: Not started'),
                      Text('Bankroll: Not started'),
                    ],
                  ),
                  SizedBox(height: layout.controlSpacing),
                  area('Player', 'No cards dealt'),
                  SizedBox(height: layout.controlSpacing),
                  const Text('Game setup and dealing are coming next.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
