import 'package:material_ui/material_ui.dart';
import '../local/chip_bet_model.dart';
import '../theme/casino_theme.dart';

class ChipBetSelector extends StatelessWidget {
  const ChipBetSelector({super.key, required this.smallestChipUnits,
    required this.onChipSelected, required this.onClear, this.onRepeat,
    this.squareLayout = true, this.showManagement = true});
  final int smallestChipUnits;
  final ValueChanged<int> onChipSelected;
  final VoidCallback onClear;
  final VoidCallback? onRepeat;
  final bool squareLayout;
  final bool showManagement;
  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Add chips', style: TextStyle(color: gold)),
      const SizedBox(height: 4),
      SizedBox(width: squareLayout ? 144 : null,
        child: Wrap(alignment: WrapAlignment.center,
          spacing: squareLayout ? 4 : 10,
          runSpacing: squareLayout ? 4 : 10,
          children: [for (final units in ChipBetModel.denominations(smallestChipUnits))
            OutlinedButton(
              key: ValueKey('chip-$units'),
              onPressed: () => onChipSelected(units),
              style: OutlinedButton.styleFrom(
                foregroundColor: gold,
                side: BorderSide(color: gold, width: 2),
                shape: const CircleBorder(),
                minimumSize: Size(squareLayout ? 60 : 72, squareLayout ? 60 : 72),
                padding: EdgeInsets.all(squareLayout ? 3 : 8),
              ),
              child: Text(money(units),
                style: TextStyle(fontSize: squareLayout ? 11 : null)),
            ),
          ])),
      if (showManagement) ...[
        const SizedBox(height: 4),
        Wrap(alignment: WrapAlignment.center, spacing: squareLayout ? 2 : 10,
          children: [
            TextButton(onPressed: onClear,
              style: squareLayout ? TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 3)) : null,
              child: const Text('Clear Bet')),
            TextButton(onPressed: onRepeat,
              style: squareLayout ? TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 3)) : null,
              child: const Text('Repeat Bet')),
          ]),
      ],
    ]);
  }
}
