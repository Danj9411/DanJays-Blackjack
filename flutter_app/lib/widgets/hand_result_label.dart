import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

/// Only receives finalized backend-projected outcomes.
class HandResultLabel extends StatelessWidget {
  const HandResultLabel({super.key, required this.outcome, required this.netUnits});

  final WagerOutcome outcome;
  final int netUnits;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  static String resultText(WagerOutcome outcome, int netUnits) {
    final name = switch (outcome) {
      WagerOutcome.blackjack => 'Blackjack!',
      WagerOutcome.win => 'Win!',
      WagerOutcome.loss => 'Loss',
      WagerOutcome.push => 'Push',
      WagerOutcome.surrender => 'Surrender',
      WagerOutcome.evenMoney => 'Even money!',
      _ => 'Result',
    };
    final sign = netUnits > 0 ? '+' : netUnits < 0 ? '-' : '';
    return '$name $sign${money(netUnits.abs())}';
  }

  @override
  Widget build(BuildContext context) => Text(
        resultText(outcome, netUnits),
        key: const ValueKey('settled-hand-result'),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: netUnits > 0 ? const Color(0xFF8FE1A3)
              : netUnits < 0 ? const Color(0xFFFFB4AB)
              : const Color(0xFFFFD66D),
        ),
      );
}
