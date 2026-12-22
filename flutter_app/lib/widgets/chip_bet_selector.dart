import 'package:material_ui/material_ui.dart';

import '../local/chip_bet_model.dart';
import '../theme/casino_theme.dart';

/// Widget-only casino chips. Replaceable with custom art in a later phase.
class ChipBetSelector extends StatelessWidget {
  const ChipBetSelector({
    super.key,
    required this.smallestChipUnits,
    required this.onChipSelected,
    required this.onClear,
    this.onRepeat,
  });

  final int smallestChipUnits;
  final ValueChanged<int> onChipSelected;
  final VoidCallback onClear;
  final VoidCallback? onRepeat;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Add chips', style: TextStyle(color: gold)),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final units in ChipBetModel.denominations(smallestChipUnits))
              OutlinedButton(
                key: ValueKey('chip-$units'),
                onPressed: () => onChipSelected(units),
                style: OutlinedButton.styleFrom(
                  foregroundColor: gold,
                  side: BorderSide(color: gold, width: 2),
                  shape: const CircleBorder(),
                  minimumSize: const Size(72, 72),
                  padding: const EdgeInsets.all(8),
                ),
                child: Text(money(units)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          children: [
            TextButton(onPressed: onClear, child: const Text('Clear Bet')),
            TextButton(onPressed: onRepeat, child: const Text('Repeat Bet')),
          ],
        ),
      ],
    );
  }
}
