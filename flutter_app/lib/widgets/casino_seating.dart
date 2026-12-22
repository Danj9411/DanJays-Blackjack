import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';

/// A seat is a reusable presentation component; the occupant can be human,
/// AI, or absent. The game engine remains responsible for participation.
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
    return Container(
      key: ValueKey('seat-$label'),
      width: width,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFF0C3022),
        border: Border.all(color: gold, width: active ? 3 : 1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(label, textAlign: TextAlign.center,
          style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        Text(kind, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11)),
        if (child != null) ...[const SizedBox(height: 6), child!],
      ]),
    );
  }
}

/// An occupied visual position. The occupant widget may represent a human or
/// an AI; no game logic or player type is hardcoded into the seat layout.
class SeatAssignment {
  const SeatAssignment({required this.position, required this.occupant})
      : assert(position >= 1 && position <= 7);
  final int position;
  final Widget occupant;
}

/// Seven *visual* positions, not a backend player limit.
/// Desktop places seats on a shallow arc. Compact screens keep the occupied
/// seats prominent and collapse empty places into a short, scrollable strip.
class CrescentSeating extends StatelessWidget {
  const CrescentSeating({super.key, required this.player,
    required this.aiPresent, this.aiActive = false, this.aiCards,
    this.assignments, this.onEmptySeatTap});
  final Widget player;
  final bool aiPresent;
  final bool aiActive;
  final Widget? aiCards;
  /// When supplied, positions come from assignments rather than fixed seats.
  final List<SeatAssignment>? assignments;
  /// Invoked only for an unoccupied position. A null callback leaves seats
  /// informational, so existing game screens are unchanged.
  final ValueChanged<int>? onEmptySeatTap;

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
          assigned[position] ?? GestureDetector(
            key: ValueKey('empty-seat-action-$position'),
            behavior: HitTestBehavior.opaque,
            onTap: onEmptySeatTap == null ? null : () => onEmptySeatTap!(position),
            child: CasinoSeat(label: 'Seat $position', kind: 'Empty', width: 64),
          ),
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
            Wrap(key: const ValueKey('compact-occupied-seats'),
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 8, runSpacing: 8, children: occupied),
            if (empties.isNotEmpty) ...[
              const SizedBox(height: 6),
              SizedBox(height: 96,
                child: ListView(scrollDirection: Axis.horizontal,
                  shrinkWrap: true,
                  children: [for (final seat in empties)
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: seat)])),
            ],
          ]);
      }
      return Wrap(key: const ValueKey('casino-seats'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.start,
        spacing: 5, runSpacing: 8,
        children: [for (var i = 0; i < seats.length; i++)
          Padding(
            padding: EdgeInsets.only(top: (3 - (i - 3).abs()) * 12.0),
            child: seats[i],
          )],
      );
    });
  }
}
