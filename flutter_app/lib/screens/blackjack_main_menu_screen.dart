import 'package:material_ui/material_ui.dart';

import '../layout/table_layout.dart';
import '../local/local_game_session.dart';
import '../theme/casino_theme.dart';
import 'local_game_screen.dart';
import 'local_table_settings_screen.dart';

/// Navigation shell. Local sessions are created by the existing Dart engine.
class BlackjackMainMenuScreen extends StatelessWidget {
  const BlackjackMainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;
    const darkText = Color(0xFF24170C);
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: 26,
      vertical: layout.isCompact ? 12 : 18,
    );

    void showNotReady(String feature) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$feature coming in a future milestone')),
      );
    }

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(
        title: const Text('Main Menu'),
        backgroundColor: CasinoPalette.classicGreen.tableBackground,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.contentPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "DanJay's Blackjack",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: layout.isCompact ? 25 : 32,
                      fontWeight: FontWeight.bold,
                      color: gold,
                    ),
                  ),
                  SizedBox(height: layout.controlSpacing * 2),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: darkText,
                      padding: buttonPadding,
                    ),
                    onPressed: () {
                      final game = LocalGameSession.create();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LocalGameScreen(game: game),
                        ),
                      );
                    },
                    child: const Text('Local Game'),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gold,
                      side: BorderSide(color: gold, width: 1.5),
                      padding: buttonPadding,
                    ),
                    onPressed: () => showNotReady('Multiplayer'),
                    child: const Text('Multiplayer'),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gold,
                      side: BorderSide(color: gold, width: 1.5),
                      padding: buttonPadding,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LocalTableSettingsScreen(),
                        ),
                      );
                    },
                    child: const Text('Settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
