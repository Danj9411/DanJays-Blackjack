import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';

/// Desktop seats share fixed anchors regardless of hand content or phase.
class _UniformSeatGeometry extends InheritedWidget {
  const _UniformSeatGeometry({required super.child});
  static bool enabled(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_UniformSeatGeometry>() != null;
  @override
  bool updateShouldNotify(_UniformSeatGeometry oldWidget) => false;
}

class CasinoSeat extends StatelessWidget {
  const CasinoSeat({super.key, required this.label, required this.kind,
    this.child, this.active = false, this.width = 82});
  final String label;
  final String kind;
  final Widget? child;
  final bool active;
  final double width;

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    final uniform = _UniformSeatGeometry.enabled(context);
    final vacant = kind == 'Empty';
    final identity = Column(mainAxisSize: MainAxisSize.min, children: [
      Text(label, textAlign: TextAlign.center,
        style: TextStyle(color: gold, fontSize: 12,
          fontWeight: FontWeight.bold,
          decoration: active ? TextDecoration.underline : null)),
      Text(kind, textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 10)),
    ]);
    final spot = Container(
      key: ValueKey('betting-spot-$label'),
      width: 46, height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0x11000000),
        border: Border.all(color: gold, width: 1.5),
      ),
    );
    if (uniform) {
      return SizedBox(
        key: ValueKey('seat-$label'),
        width: 180, height: 180,
        child: Stack(clipBehavior: Clip.none,
          alignment: Alignment.topCenter, children: [
          if (child != null)
            Positioned(top: 0, left: 0, right: 0, height: 130,
              // Keep the seat and name anchored while the card content grows
              // upward and outward. Unlike FittedBox this never shrinks cards.
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                minWidth: 0, maxWidth: 360,
                minHeight: 0, maxHeight: 320,
                child: child!,
              )),
          if (vacant)
            Positioned(bottom: 34, child: spot),
          Positioned(bottom: 0, left: 0, right: 0, child: identity),
        ]),
      );
    }
    return SizedBox(
      key: ValueKey('seat-$label'),
      width: width,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (child != null) ...[child!, const SizedBox(height: 5)],
        if (vacant) ...[spot, const SizedBox(height: 3)],
        identity,
      ]),
    );
  }
}

class SeatAssignment {
  const SeatAssignment({required this.position, required this.occupant})
      : assert(position >= 1 && position <= 7);
  final int position;
  final Widget occupant;
}

class CrescentSeating extends StatelessWidget {
  const CrescentSeating({super.key, required this.player,
    required this.aiPresent, this.aiActive = false, this.aiCards,
    this.assignments, this.onEmptySeatTap, this.onOccupiedSeatTap,
    this.localSeatPosition = 4});
  final Widget player;
  final bool aiPresent;
  final bool aiActive;
  final Widget? aiCards;
  final List<SeatAssignment>? assignments;
  final ValueChanged<int>? onEmptySeatTap;
  final ValueChanged<int>? onOccupiedSeatTap;
  final int localSeatPosition;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final availableWidth = constraints.maxWidth;
      final compact = availableWidth < 820 || MediaQuery.sizeOf(context).height < 500;
      final aiSeat = CasinoSeat(label: 'Seat 3',
        kind: aiPresent ? 'AI player' : 'Empty',
        width: aiCards == null ? 82 : 190,
        active: aiActive,
        child: aiPresent ? (aiCards ?? const Text('Waiting to deal',
          textAlign: TextAlign.center)) : null);
      final assigned = <int, Widget>{};
      if (assignments != null) {
        for (final assignment in assignments!) {
          if (assignment.position < 1 || assignment.position > 7 ||
              assigned.containsKey(assignment.position)) {
            throw ArgumentError('Seat positions must be unique and between 1 and 7');
          }
          assigned[assignment.position] = assignment.occupant;
        }
      } else {
        assigned[3] = aiSeat;
        assigned[4] = player;
      }
      final seats = <Widget>[
        for (var position = 1; position <= 7; position++)
          assigned[position] == null
              ? compact
                  ? GestureDetector(
                      key: ValueKey('empty-seat-action-$position'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onEmptySeatTap == null ? null : () => onEmptySeatTap!(position),
                      child: CasinoSeat(label: 'Seat $position', kind: 'Empty', width: 64))
                  : _DesktopSeatAction(
                      actionKey: ValueKey('empty-seat-action-$position'),
                      onTap: onEmptySeatTap == null ? null : () => onEmptySeatTap!(position),
                      child: CasinoSeat(label: 'Seat $position', kind: 'Empty', width: 64))
              : position == localSeatPosition || onOccupiedSeatTap == null
                  ? assigned[position]!
                  : compact
                      ? GestureDetector(
                          key: ValueKey('occupied-seat-action-$position'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onOccupiedSeatTap!(position),
                          child: assigned[position]!)
                      : _DesktopSeatAction(
                          actionKey: ValueKey('occupied-seat-action-$position'),
                          onTap: () => onOccupiedSeatTap!(position),
                          child: assigned[position]!),
      ];
      if (compact) {
        final occupied = <Widget>[
          for (var i = 0; i < seats.length; i++)
            if (assigned.containsKey(i + 1)) seats[i],
        ];
        final empties = <Widget>[
          for (var i = 0; i < seats.length; i++)
            if (!assigned.containsKey(i + 1)) seats[i],
        ];
        return Column(key: const ValueKey('casino-seats'),
          mainAxisSize: MainAxisSize.min, children: [
            SizedBox(height: 172,
              child: SingleChildScrollView(scrollDirection: Axis.horizontal,
                child: Row(key: const ValueKey('compact-occupied-seats'),
                  mainAxisSize: MainAxisSize.min,
                  children: [for (final seat in occupied)
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(width: 166, height: 166,
                        child: FittedBox(fit: BoxFit.scaleDown,
                          child: seat)))]))),
            if (empties.isNotEmpty) ...[
              const SizedBox(height: 4),
              SizedBox(height: 100,
                child: ListView(scrollDirection: Axis.horizontal,
                  shrinkWrap: true,
                  children: [for (final seat in empties)
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: seat)])),
            ],
          ]);
      }

      const horizontal = <double>[0.0, 0.12, 0.25, 0.50, 0.75, 0.88, 1.0];
      const vertical = <double>[0.0, 0.20, 0.43, 0.57, 0.43, 0.20, 0.0];
      final scale = (availableWidth / 900).clamp(1.0, 1.6);
      final scaledWidth = 900.0 * scale;
      final scaledHeight = 500.0 * scale;
      return SizedBox(
        key: const ValueKey('casino-seats'),
        width: availableWidth,
        height: scaledHeight,
        child: Center(child: SizedBox(
          width: scaledWidth,
          height: scaledHeight,
          child: FittedBox(fit: BoxFit.fill,
            child: SizedBox(width: 900, height: 500,
              child: Stack(children: [
                for (var i = 0; i < seats.length; i++)
                  Positioned(
                    key: ValueKey('crescent-position-${i + 1}'),
                    left: 720 * horizontal[i],
                    top: 320 * vertical[i],
                    width: 180,
                    height: 180,
                    child: _UniformSeatGeometry(child: seats[i]),
                  ),
              ]),
            ),
          ),
        )),
      );
    });
  }
}

/// Keeps the full 180x180 seat artwork stationary, but limits its desktop
/// hit target to an 80x32 rectangle over the seat label.
class _DesktopSeatAction extends StatelessWidget {
  const _DesktopSeatAction({required this.child, required this.actionKey, this.onTap});
  final Widget child;
  final Key actionKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180, height: 180,
    child: Stack(children: [
      IgnorePointer(child: child),
      Positioned(bottom: 0, left: 50, width: 80, height: 32,
        child: GestureDetector(
          key: actionKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const SizedBox.expand())),
    ]),
  );
}
