import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Read-only game status. Never infers wins or payouts from card faces.
class TableStatusPanel extends StatelessWidget {
  const TableStatusPanel({super.key, required this.view});

  final TableView view;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  static String phaseLabel(SessionPhase phase) {
    switch (phase) {
      case SessionPhase.idle:
        return 'Preparing table';
      case SessionPhase.betting:
        return 'Place your bet';
      case SessionPhase.roundActive:
        return 'Round in progress';
      case SessionPhase.insuranceDecision:
        return 'Insurance decision';
      case SessionPhase.playerTurns:
        return 'Playing hands';
      case SessionPhase.settlementPending:
        return 'Settlement pending';
      case SessionPhase.roundSettled:
        return 'Round settled';
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('ROUND ${view.roundNumber} • ${phaseLabel(view.phase)}',
            key: const ValueKey('round-phase'),
            textAlign: TextAlign.center,
            style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        if (view.viewerMainBetUnits != null)
          Text('Your main wager: ${money(view.viewerMainBetUnits!)}',
              key: const ValueKey('main-wager')),
        if (view.viewerSideBetUnits != null && view.viewerSideBetUnits! > 0)
          Text('Your side wager: ${money(view.viewerSideBetUnits!)}'),
      ],
    );
  }
}
