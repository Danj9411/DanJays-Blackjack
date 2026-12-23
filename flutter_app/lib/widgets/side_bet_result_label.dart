import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Read-only presentation of an already settled side wager.
/// Payout includes the returned stake; net excludes it.
class SideBetResultLabel extends StatelessWidget {
  const SideBetResultLabel({
    super.key,
    required this.stakeUnits,
    required this.won,
  }) : assert(stakeUnits > 0);

  final int stakeUnits;
  final bool won;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final accent = CasinoPalette.classicGreen.accent;
    final payoutUnits = won ? stakeUnits * 10 : 0;
    final netUnits = payoutUnits - stakeUnits;
    return Semantics(
      label: won
          ? 'Side bet won. Stake ${money(stakeUnits)}. Payout ${money(payoutUnits)}. Net gain ${money(netUnits)}.'
          : 'Side bet lost. Stake ${money(stakeUnits)}. Net loss ${money(stakeUnits)}.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(won ? 'SIDE BET WON' : 'SIDE BET LOST',
              style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
          Text('Stake ${money(stakeUnits)}', style: TextStyle(color: accent)),
          Text(won
              ? 'Payout ${money(payoutUnits)} (net +${money(netUnits)})'
              : 'Net -${money(stakeUnits)}',
              style: TextStyle(color: accent)),
        ],
      ),
    );
  }
}
