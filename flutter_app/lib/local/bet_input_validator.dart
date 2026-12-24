/// Validates player-entered dollar amounts in quarter-dollar ledger units.
/// This is UI validation only; the game engine remains authoritative.
class BetInputResult {
  const BetInputResult({this.units, this.message});

  final int? units;
  final String? message;
  bool get isValid => units != null && message == null;
}

class BetInputValidator {
  const BetInputValidator._();

  static String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

  static BetInputResult validate(String input, {
    required int minimumUnits,
    required int? maximumUnits,
    required int affordableUnits,
    required int smallestChipUnits,
  }) {
    final text = input.trim();
    if (text.isEmpty) {
      return const BetInputResult(message: 'Enter a bet amount.');
    }
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
    if (match == null) {
      return const BetInputResult(message: 'Use a dollar amount, such as 5.00.');
    }
    final dollars = int.tryParse(match.group(1)!);
    final cents = int.tryParse((match.group(2) ?? '').padRight(2, '0'));
    if (dollars == null || cents == null || dollars > 1000000) {
      return const BetInputResult(message: 'Enter a smaller, valid bet amount.');
    }
    if (cents % 25 != 0) {
      return const BetInputResult(message: 'Bets must use 25-cent accounting increments.');
    }
    final units = dollars * 4 + cents ~/ 25;
    if (units < minimumUnits) {
      return BetInputResult(message: 'Minimum bet is ${money(minimumUnits)}.');
    }
    if (maximumUnits != null && units > maximumUnits) {
      return BetInputResult(message: 'Table maximum is ${money(maximumUnits)}.');
    }
    if (units > affordableUnits) {
      return const BetInputResult(message: 'Not enough bankroll for that bet.');
    }
    if (smallestChipUnits <= 0 || units % smallestChipUnits != 0) {
      return BetInputResult(message: 'Use ${money(smallestChipUnits > 0 ? smallestChipUnits : 1)} chip increments.');
    }
    return BetInputResult(units: units);
  }
}
