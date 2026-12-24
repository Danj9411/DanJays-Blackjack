import 'package:material_ui/material_ui.dart';

/// Only displays finalized backend-projected main-hand net amounts.
class HandResultLabel extends StatelessWidget {
  const HandResultLabel({super.key, required this.netUnits});

  final int netUnits;

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  static String amountText(int netUnits) {
    final sign = netUnits > 0 ? '+' : netUnits < 0 ? '-' : '';
    return '$sign${money(netUnits.abs())}';
  }

  @override
  Widget build(BuildContext context) => Text(
        amountText(netUnits),
        key: const ValueKey('settled-hand-result'),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: netUnits > 0 ? const Color(0xFF8FE1A3)
              : netUnits < 0 ? const Color(0xFFFFB4AB)
              : const Color(0xFFFFD66D),
        ),
      );
}
