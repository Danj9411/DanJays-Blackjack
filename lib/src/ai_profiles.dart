import 'dart:math';

/// Bot betting configuration, independent from its gameplay decision policy.
/// Multipliers apply to the table minimum and are capped by available bankroll
/// and, when supplied, the host's table maximum.
class AiBettingProfile {
  final int mainBetMultiplier;
  final bool placeSideBet;
  const AiBettingProfile({this.mainBetMultiplier = 1, this.placeSideBet = false})
      : assert(mainBetMultiplier > 0);

  int mainWager(int minimumUnits, int bankrollUnits, {int? maximumUnits}) {
    if (minimumUnits <= 0 || bankrollUnits < minimumUnits ||
        (maximumUnits != null && maximumUnits < minimumUnits)) {
      throw StateError('AI cannot afford the table minimum');
    }
    final desired = minimumUnits * mainBetMultiplier;
    final capped = maximumUnits == null ? desired : min(desired, maximumUnits);
    return capped <= bankrollUnits ? capped : minimumUnits;
  }

  int? sideWager(int minimumUnits, int remainingUnits) =>
      placeSideBet && remainingUnits >= minimumUnits ? minimumUnits : null;
}

/// Assign unique display names from a caller-supplied list. IDs remain stable
/// and separate from display names; a file loader can supply names later.
class AiNamePool {
  final List<String> _remaining;
  final Random _random;

  AiNamePool(Iterable<String> names, {Random? random})
      : _remaining = names.map((name) => name.trim())
            .where((name) => name.isNotEmpty).toSet().toList(),
        _random = random ?? Random();

  String next(String fallback) {
    if (_remaining.isEmpty) return fallback;
    return _remaining.removeAt(_random.nextInt(_remaining.length));
  }
}
