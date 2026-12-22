import 'package:material_ui/material_ui.dart';

/// The controls follow the same maximum footprint as the crescent rather
/// than spreading independently across an ultrawide window.
class TableControlDock extends StatelessWidget {
  const TableControlDock({super.key, this.chips, required this.actions, this.error});
  final Widget? chips;
  final Widget actions;
  final Widget? error;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
    final narrow = limits.maxWidth < 580;
    final dockWidth = limits.maxWidth.clamp(0.0, 1440.0);
    return Center(child: SizedBox(width: dockWidth,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (narrow)
          Column(children: [
            if (chips != null) Align(alignment: Alignment.centerLeft, child: chips!),
            Align(alignment: Alignment.centerRight, child: actions),
          ])
        else
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (chips != null) Expanded(
              child: Align(alignment: Alignment.bottomLeft, child: chips!)),
            Expanded(child: Align(alignment: Alignment.bottomRight, child: actions)),
          ]),
        ?error,
      ]),
    ));
  });
}
