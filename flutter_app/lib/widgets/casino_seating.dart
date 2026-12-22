import 'package:material_ui/material_ui.dart';
import '../theme/casino_theme.dart';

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
      key: ValueKey('seat-$label'), width: width,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: const Color(0xFF0C3022),
        border: Border.all(color: gold, width: active ? 3 : 1),
        borderRadius: BorderRadius.circular(16)),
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

/// Seven visual positions, not an engine-enforced table capacity.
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
      final wide = constraints.maxWidth >= 820;
      final seats = <Widget>[
        const CasinoSeat(label: 'Seat 1', kind: 'Empty'),
        const CasinoSeat(label: 'Seat 2', kind: 'Empty'),
        CasinoSeat(label: 'Seat 3', kind: aiPresent ? 'AI player' : 'Empty',
          active: aiActive, width: aiCards == null ? 82 : 190,
          child: aiPresent ? (aiCards ?? const Text('Waiting to deal', textAlign: TextAlign.center)) : null),
        player,
        const CasinoSeat(label: 'Seat 5', kind: 'Empty'),
        const CasinoSeat(label: 'Seat 6', kind: 'Empty'),
        const CasinoSeat(label: 'Seat 7', kind: 'Empty'),
      ];
      return Wrap(key: const ValueKey('casino-seats'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.start,
        spacing: wide ? 6 : 10, runSpacing: 10,
        children: [for (var i = 0; i < seats.length; i++)
          Padding(padding: EdgeInsets.only(top: wide ? (3 - (i - 3).abs()) * 14.0 : 0),
            child: seats[i])],
      );
    });
  }
}
