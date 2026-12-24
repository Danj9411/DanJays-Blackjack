import 'package:material_ui/material_ui.dart';

/// Controls belong to the table's geometry, not to the bottom of the window.
/// Desktop uses the same 900px reference width and scale as CrescentSeating.
class TableSceneControls extends StatelessWidget {
  const TableSceneControls({super.key, required this.controls});
  final Widget controls;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
    final width = limits.maxWidth;
    final compact = width < 820 || MediaQuery.sizeOf(context).height < 500;
    if (compact) {
      return Center(child: controls);
    }
    final scale = (width / 900).clamp(1.0, 1.6);
    return Center(child: SizedBox(
      key: const ValueKey('proportional-table-controls'),
      width: 900 * scale,
      height: 210 * scale,
      child: FittedBox(fit: BoxFit.fill, alignment: Alignment.topCenter,
        child: SizedBox(width: 900, height: 210, child: controls)),
    ));
  });
}
