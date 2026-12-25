import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';
import 'casino_seating.dart';

/// First-pass Android landscape table. Desktop seating remains unchanged.
/// The table and the control dock have separate, bounded screen regions.
class MobileLandscapeTable extends StatelessWidget {
  const MobileLandscapeTable({super.key, required this.dealer,
    required this.player, required this.assignments,
    required this.localSeatPosition, this.controls,
    this.onEmptySeatTap, this.onOccupiedSeatTap});

  final Widget dealer;
  final Widget player;
  final List<SeatAssignment> assignments;
  final int localSeatPosition;
  final Widget? controls;
  final ValueChanged<int>? onEmptySeatTap;
  final ValueChanged<int>? onOccupiedSeatTap;

  @override
  Widget build(BuildContext context) {
    final occupied = {for (final a in assignments) a.position: a.occupant};
    final gold = CasinoPalette.classicGreen.accent;
    // These anchors form a shallow horseshoe around the central dealer.
    // They are independent of the player's actual seat number.
    final opponents = <int>[
      for (var position = 1; position <= 7; position++)
        if (position != localSeatPosition) position,
    ];
    const anchors = <Alignment>[
      Alignment(-0.90, -0.85), Alignment(-0.75, -0.12),
      Alignment(-0.57, 0.62), Alignment(0.57, 0.62),
      Alignment(0.75, -0.12), Alignment(0.90, -0.85),
    ];
    return LayoutBuilder(builder: (context, size) {
      final dockHeight = (size.maxHeight * 0.30).clamp(94.0, 148.0).toDouble();
      return Column(children: [
        Expanded(child: SizedBox.expand(child: LayoutBuilder(builder: (context, stage) {
          final w = stage.maxWidth;
          final h = stage.maxHeight;
          final opponentWidth = (w * 0.18).clamp(78.0, 145.0).toDouble();
          final opponentHeight = (h * 0.49).clamp(58.0, 120.0).toDouble();
          Widget scaledSeat(Widget seat, double width, double height) =>
            SizedBox(width: width, height: height,
              child: FittedBox(fit: BoxFit.scaleDown, child: seat));
          return Stack(key: const ValueKey('mobile-table-stage'), children: [
            for (var i = 0; i < opponents.length; i++)
              Align(alignment: anchors[i], child: SizedBox(
                width: opponentWidth, height: opponentHeight,
                child: GestureDetector(
                  key: ValueKey(occupied.containsKey(opponents[i])
                    ? 'occupied-seat-action-${opponents[i]}'
                    : 'empty-seat-action-${opponents[i]}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: occupied.containsKey(opponents[i])
                    ? onOccupiedSeatTap == null ? null
                      : () => onOccupiedSeatTap!(opponents[i])
                    : onEmptySeatTap == null ? null
                      : () => onEmptySeatTap!(opponents[i]),
                  child: scaledSeat(occupied[opponents[i]] ??
                    CasinoSeat(label: 'Seat ${opponents[i]}',
                      kind: 'Empty', width: 64),
                    opponentWidth, opponentHeight),
                ),
              )),
            Align(alignment: const Alignment(0, -0.92),
              child: SizedBox(width: w * 0.36, height: h * 0.44,
                child: FittedBox(fit: BoxFit.scaleDown, child: dealer))),
            Align(alignment: const Alignment(0, 0.92),
              child: SizedBox(
                key: const ValueKey('mobile-player-region'),
                width: w * 0.48, height: h * 0.52,
                child: FittedBox(fit: BoxFit.scaleDown, child: player))),
          ]);
        }))),
        Container(
          key: const ValueKey('mobile-fixed-control-dock'),
          height: dockHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF10291F),
            border: Border(top: BorderSide(color: gold, width: 2))),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: controls == null ? const SizedBox.shrink() :
            FittedBox(fit: BoxFit.scaleDown,
              child: SizedBox(width: 780, height: 340, child: controls!)),
        ),
      ]);
    });
  }
}
