import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import 'layout/table_layout.dart';
import 'local/local_table_settings.dart';
import 'screens/blackjack_main_menu_screen.dart';
import 'theme/casino_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalTablePreferences.load();
  runApp(const DanJaysBlackjackApp());
}

/// The graphical shell is intentionally separate from the game engine.
class DanJaysBlackjackApp extends StatelessWidget {
  const DanJaysBlackjackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "DanJay's Blackjack",
      debugShowCheckedModeBanner: false,
      theme: CasinoTheme.dark(),
      home: const BlackjackWelcomeScreen(),
    );
  }
}

class BlackjackWelcomeScreen extends StatelessWidget {
  const BlackjackWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const engineName = 'BlackjackSession';
    final Type engineType = BlackjackSession;
    final layout = TableLayout.of(context);
    final compact = layout.isCompact;
    final gold = CasinoPalette.classicGreen.accent;

    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.contentPadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: layout.contentPadding,
                    vertical: compact ? 18 : 32,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C3022),
                    borderRadius: BorderRadius.circular(compact ? 22 : 38),
                    border: Border.all(color: gold, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.style, size: compact ? 36 : 52, color: gold),
                      SizedBox(height: layout.controlSpacing),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 14 : 30,
                          vertical: compact ? 10 : 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3D1518),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: gold, width: 2),
                        ),
                        child: Text(
                          "DanJay's Blackjack",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: compact ? 25 : 38,
                            fontWeight: FontWeight.bold,
                            color: gold,
                          ),
                        ),
                      ),
                      SizedBox(height: layout.controlSpacing),
                      Text(
                        '♠  ♥  ♦  ♣',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 19, color: gold),
                      ),
                      SizedBox(height: layout.controlSpacing),
                      Text(
                        'Welcome to the Table',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: compact ? 18 : 24,
                          color: const Color(0xFFF5EBD3),
                        ),
                      ),
                      SizedBox(height: layout.controlSpacing * 1.5),
                      Text(
                        'Engine connected: $engineName ($engineType)',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFB9D9C3)),
                      ),
                      SizedBox(height: layout.controlSpacing * 1.5),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: const Color(0xFF24170C),
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 26 : 46,
                            vertical: compact ? 12 : 18,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const BlackjackMainMenuScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Play Blackjack',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: compact ? 16 : 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
