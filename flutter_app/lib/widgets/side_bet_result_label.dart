import 'package:material_ui/material_ui.dart';

import '../theme/casino_theme.dart';

/// Compact, single-line result for a side wager that has already settled.
/// Display the net change, not the gross payout, to preserve card space.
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
    final netUnits = won ? stakeUnits * 9 : -stakeUnits;
    final label = won
        ? 'Side Bet Won +${money(netUnits)}'
        : 'Side Bet Lost -${money(-netUnits)}';
    return Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: CasinoPalette.classicGreen.accent,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
