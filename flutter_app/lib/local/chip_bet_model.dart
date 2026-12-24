/// Pure UI betting helper. Amounts are quarter-dollar ledger units.
/// The backend still validates and commits every wager.
class ChipBetModel {
  const ChipBetModel._();

  /// Chip denominations are multiples of the configured smallest chip.
  /// Deduplication avoids repeated buttons when the minimum is large.
  static List<int> denominations(int smallestChipUnits) {
    if (smallestChipUnits <= 0) throw ArgumentError.value(smallestChipUnits);
    return List.unmodifiable(<int>{
      smallestChipUnits,
      smallestChipUnits * 2,
      smallestChipUnits * 4,
      smallestChipUnits * 20,
    }.toList()..sort());
  }

  static int? addChip(int currentUnits, int chipUnits, {
    required int affordableUnits,
    required int? maximumUnits,
  }) {
    if (currentUnits < 0 || chipUnits <= 0 || affordableUnits < 0) return null;
    final ceiling = maximumUnits == null || maximumUnits > affordableUnits
        ? affordableUnits : maximumUnits;
    if (currentUnits > ceiling || chipUnits > ceiling - currentUnits) return null;
    return currentUnits + chipUnits;
  }
}
