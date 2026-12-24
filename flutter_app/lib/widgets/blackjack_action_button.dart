import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Consistent, readable, touch-friendly actions. Availability comes from the engine.
class BlackjackActionButton extends StatelessWidget {
  const BlackjackActionButton({super.key, required this.action, required this.onPressed});

  final PlayerAction action;
  final VoidCallback onPressed;

  static String label(PlayerAction action) => switch (action) {
        PlayerAction.hit => 'Hit',
        PlayerAction.stand => 'Stand',
        PlayerAction.doubleDown => 'Double Down',
        PlayerAction.split => 'Split',
        PlayerAction.surrender => 'Surrender',
      };

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    final primary = action == PlayerAction.hit || action == PlayerAction.stand;
    final style = primary
        ? FilledButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: const Color(0xFF123526),
            minimumSize: const Size(112, 44),
          )
        : OutlinedButton.styleFrom(
            foregroundColor: gold,
            side: BorderSide(color: gold),
            minimumSize: const Size(112, 44),
          );
    final text = Text(label(action));
    return primary
        ? FilledButton(key: ValueKey('action-${action.name}'), style: style,
            onPressed: onPressed, child: text)
        : OutlinedButton(key: ValueKey('action-${action.name}'), style: style,
            onPressed: onPressed, child: text);
  }
}
