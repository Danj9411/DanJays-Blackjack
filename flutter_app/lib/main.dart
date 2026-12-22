import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const DanJaysBlackjackApp());

/// The graphical shell is intentionally separate from the game engine.
class DanJaysBlackjackApp extends StatelessWidget {
  const DanJaysBlackjackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "DanJay's Blackjack",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B42),
          brightness: Brightness.dark,
        ),
      ),
      home: const BlackjackWelcomeScreen(),
    );
  }
}

class BlackjackWelcomeScreen extends StatelessWidget {
  const BlackjackWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // This is a compile-time check of the path dependency, not a live game.
    const engineName = 'BlackjackSession';
    final Type engineType = BlackjackSession;

    return Scaffold(
      backgroundColor: const Color(0xFF103D2B),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.style, size: 64, color: Color(0xFFD4AF37)),
                const SizedBox(height: 18),
                const Text(
                  "DanJay's Blackjack",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD4AF37),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Welcome to the Table',
                    style: TextStyle(fontSize: 18)),
                const SizedBox(height: 20),
                Text('Engine connected: $engineName ($engineType)',
                    textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Table coming next!')),
                    );
                  },
                  child: const Text('Play Blackjack'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
