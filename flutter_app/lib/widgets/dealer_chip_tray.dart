import 'package:material_ui/material_ui.dart';

/// Decorative tray foundation. It intentionally does not represent the
/// shared-pot balance until denomination-aware chip accounting is connected.
class DealerChipTray extends StatelessWidget {
  const DealerChipTray({super.key});

  @override
  Widget build(BuildContext context) {
    const colors = <Color>[
      Color(0xFFB3262E), Color(0xFF1E66A3),
      Color(0xFF167A50), Color(0xFF212121),
    ];
    return Semantics(
      label: 'Dealer chip tray, decorative',
      child: Container(
        key: const ValueKey('dealer-chip-tray'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0xFF25302C),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF8B9A91), width: 2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final color in colors)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: const Color(0xFFF5E5BD), width: 3),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
