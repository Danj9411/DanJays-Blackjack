import 'package:material_ui/material_ui.dart';

/// Brings the complete seating stage (including controls) toward the dealer.
/// Both are laid out in one Stack, so overlapping content remains hit-testable.
class DealerCrescentComposition extends StatelessWidget {
  const DealerCrescentComposition({super.key, required this.dealer,
    required this.tableStage});
  final Widget dealer;
  final Widget tableStage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
    final width = limits.maxWidth;
    final compact = width < 820 || MediaQuery.sizeOf(context).height < 500;
    if (compact) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        dealer,
        const SizedBox(height: 8),
        tableStage,
      ]);
    }
    final scale = (width / 900).clamp(1.0, 1.6);
    final stageHeight = 500.0 * scale;
    // The reference screenshot shows about 80px of excess gap at a
    // 1200px-wide table. Shift by 60 reference pixels, scaled with the table.
    final overlap = 60.0 * scale;
    return Stack(key: const ValueKey('dealer-crescent-composition'),
      children: [
        // This column establishes the combined height without adding the
        // overlap back as empty space below the controls.
        Column(mainAxisSize: MainAxisSize.min, children: [
          dealer,
          SizedBox(height: stageHeight - overlap),
        ]),
        Positioned(left: 0, right: 0, bottom: 0,
          child: tableStage),
      ],
    );
  });
}
