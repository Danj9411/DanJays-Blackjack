import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';
import 'dealer_chip_tray.dart';

/// Read-only phase indicator; financial details belong with each hand.
class TableStatusPanel extends StatelessWidget {
  const TableStatusPanel({super.key, required this.view});

  final TableView view;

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
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const DealerChipTray(),
      const SizedBox(height: 8),
      Text('ROUND ${view.roundNumber} • ${phaseLabel(view.phase)}',
        key: const ValueKey('round-phase'),
        textAlign: TextAlign.center,
        style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
    ]);
  }
}
