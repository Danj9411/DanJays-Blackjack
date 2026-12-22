import 'package:material_ui/material_ui.dart';

/// Table-relative controls. Both corners are reserved; the center belongs to
/// seats and hands. Compact screens use a non-overlapping wrapping layout.
class TableControlDock extends StatelessWidget {
  const TableControlDock({super.key, this.chips, this.leftActions,
    required this.actions, this.error});
  final Widget? chips;
  final Widget? leftActions;
  final Widget actions;
  final Widget? error;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
    final narrow = limits.maxWidth < 580;
    final left = leftActions ?? chips;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (narrow)
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12,
          runSpacing: 8, children: [
            ?left,
            actions,
          ])
      else
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          SizedBox(width: 310,
            child: Align(alignment: Alignment.bottomLeft,
              child: left ?? const SizedBox.shrink())),
          const Spacer(),
          SizedBox(width: 310,
            child: Align(alignment: Alignment.bottomRight, child: actions)),
        ]),
      ?error,
    ]);
  });
}
