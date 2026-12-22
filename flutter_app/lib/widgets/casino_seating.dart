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

/// Seven *visual* positions, not a backend player limit.
/// Desktop places seats on a shallow arc. Compact screens keep the occupied
/// seats prominent and collapse empty places into a short, scrollable strip.
class CrescentSeating extends StatelessWidget {
  const CrescentSeating({super.key, required this.player,
    required this.aiPresent, this.aiActive = false, this.aiCards});
  final Widget player;
  final bool aiPresent;
  final bool aiActive;
  final Widget? aiCards;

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
      final empties = <Widget>[
        const CasinoSeat(label: 'Seat 1', kind: 'Empty', width: 64),
        const CasinoSeat(label: 'Seat 2', kind: 'Empty', width: 64),
        const CasinoSeat(label: 'Seat 5', kind: 'Empty', width: 64),
        const CasinoSeat(label: 'Seat 6', kind: 'Empty', width: 64),
        const CasinoSeat(label: 'Seat 7', kind: 'Empty', width: 64),
      ];
      if (compact) {
        return Column(key: const ValueKey('casino-seats'),
          mainAxisSize: MainAxisSize.min, children: [
            // Occupied seats remain discoverable without scrolling past empties.
            Wrap(key: const ValueKey('compact-occupied-seats'),
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 8, runSpacing: 8,
              children: [aiSeat, player]),
            const SizedBox(height: 6),
            // Two lines of seat text plus padding need more than 65px.
            // Reserve enough height to avoid RenderFlex overflow in tests.
            SizedBox(height: 96,
              child: ListView(scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                children: [for (final seat in empties)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: seat)])),
          ]);
      }
      // Center seats sit nearer the viewer; outer seats recede toward dealer.
      final positions = <Widget>[
        empties[0], empties[1], aiSeat, player,
        empties[2], empties[3], empties[4],
      ];
      return Wrap(key: const ValueKey('casino-seats'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.start,
        spacing: 5, runSpacing: 8,
        children: [for (var i = 0; i < positions.length; i++)
          Padding(
            padding: EdgeInsets.only(top: (3 - (i - 3).abs()) * 12.0),
            child: positions[i],
          )],
      );
    });
  }
}
