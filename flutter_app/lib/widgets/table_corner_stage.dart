import 'package:material_ui/material_ui.dart';
import 'casino_seating.dart';

/// The table's lower side pockets hold controls alongside the lowest seats.
/// Seats and controls share one phase-independent vertical offset.
class TableCornerStage extends StatelessWidget {
  const TableCornerStage({super.key, required this.seating, this.controls});
  final CrescentSeating seating;
  final Widget? controls;

  // The dealer uses only the center of the felt. The outer seats may rise
  // alongside that central area without moving relative to one another.
  static const double recoveredTopSpace = 105;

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
    final originalHeight = 500.0 * scale;
    final lift = recoveredTopSpace * scale;
    const controlHeight = 240.0;
    const bottomInset = 130.0;
    return SizedBox(
      key: const ValueKey('table-corner-stage'),
      width: width,
      height: originalHeight - lift,
      child: Stack(clipBehavior: Clip.none, children: [
        // Preserve the full crescent constraints. Only its shared position
        // changes, so seat spacing and scaling remain identical.
        Positioned(top: -lift, left: 0, width: width,
          height: originalHeight, child: seating),
        Positioned(
          left: (width - stageWidth) / 2,
          bottom: bottomInset * scale,
          width: stageWidth,
          height: controlHeight * scale,
          child: FittedBox(fit: BoxFit.fill,
            child: SizedBox(width: 900, height: controlHeight,
              child: Align(alignment: Alignment.bottomCenter,
                child: SizedBox(key: const ValueKey('protected-control-region'),
                  width: 900, child: controls!)))),
        ),
      ]),
    );
  });
}
