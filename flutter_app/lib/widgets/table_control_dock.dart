import 'package:material_ui/material_ui.dart';

/// Table-relative controls. Warnings float over the unused center rather
/// than changing the height or position of the betting and action controls.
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
    final controlRow = narrow
      ? Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12,
          runSpacing: 8, children: [
            ?left,
            actions,
          ])
      : Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          SizedBox(width: 310,
            child: Align(alignment: Alignment.bottomLeft,
              child: left ?? const SizedBox.shrink())),
          const Spacer(),
          SizedBox(width: 310,
            child: Align(alignment: Alignment.bottomRight, child: actions)),
        ]);
    return Stack(clipBehavior: Clip.none, children: [
      controlRow,
      if (error != null)
        Positioned(top: 0, left: 0, right: 0,
          child: IgnorePointer(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Container(
              key: const ValueKey('table-warning-overlay'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF263A32),
                borderRadius: BorderRadius.circular(6),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(color: Color(0xFFFFB4AB), fontSize: 13),
                textAlign: TextAlign.center,
                child: error!,
              ),
            ),
          )))),
    ]);
  });
}
