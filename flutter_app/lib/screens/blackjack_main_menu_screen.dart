import 'package:material_ui/material_ui.dart';

import '../layout/table_layout.dart';
import '../theme/casino_theme.dart';

/// Navigation shell only. Game creation and LAN actions arrive in later phases.
class BlackjackMainMenuScreen extends StatelessWidget {
  const BlackjackMainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = TableLayout.of(context);
    final gold = CasinoPalette.classicGreen.accent;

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
                    onPressed: () => showNotReady('Local Game'),
                    child: const Text('Local Game'),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  OutlinedButton(
                    onPressed: () => showNotReady('Multiplayer'),
                    child: const Text('Multiplayer'),
                  ),
                  SizedBox(height: layout.controlSpacing),
                  OutlinedButton(
                    onPressed: () => showNotReady('Settings'),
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
