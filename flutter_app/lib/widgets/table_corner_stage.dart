import 'package:material_ui/material_ui.dart';
import 'casino_seating.dart';

/// The table's bottom corners are reserved for controls, alongside the lower
/// seats rather than beneath the entire 500px stage. The middle stays clear.
class TableCornerStage extends StatelessWidget {
  const TableCornerStage({super.key, required this.seating, this.controls});
  final CrescentSeating seating;
  final Widget? controls;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
    final width = limits.maxWidth;
    final compact = width < 820 || MediaQuery.sizeOf(context).height < 500;
    if (compact || controls == null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        seating,
        if (controls != null)
          Padding(key: const ValueKey('protected-control-region'),
            padding: const EdgeInsets.only(top: 8), child: controls!),
      ]);
    }
    final scale = (width / 900).clamp(1.0, 1.6);
    final stageWidth = 900.0 * scale;
    final stageHeight = 500.0 * scale;
    return SizedBox(
      key: const ValueKey('table-corner-stage'),
      width: width,
      height: stageHeight,
      child: Stack(children: [
        seating,
        Positioned(left: (width - stageWidth) / 2, bottom: 0,
          width: stageWidth, height: 200 * scale,
          child: FittedBox(fit: BoxFit.fill,
            child: SizedBox(width: 900, height: 200,
              child: Align(alignment: Alignment.bottomCenter,
                child: SizedBox(key: const ValueKey('protected-control-region'),
                  width: 900, child: controls!)))),
        ),
      ]),
    );
  });
}
