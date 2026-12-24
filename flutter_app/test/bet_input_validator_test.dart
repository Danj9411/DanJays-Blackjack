import 'package:danjays_blackjack_app/local/bet_input_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BetInputResult check(String input, {int? max, int chip = 1, int affordable = 100}) =>
      BetInputValidator.validate(input, minimumUnits: 5,
          maximumUnits: max, affordableUnits: affordable, smallestChipUnits: chip);

  test('accepts a valid wager in ledger units', () {
    expect(check('5.00').units, 20);
    expect(check('1.25').units, 5);
  });

  test('explains empty and malformed input', () {
    expect(check('').message, 'Enter a bet amount.');
    expect(check('abc').message, contains('dollar amount'));
    expect(check('1.20').message, contains('25-cent'));
  });

  test('distinguishes table minimum, maximum and bankroll', () {
    expect(check('1.00').message, 'Minimum bet is \$1.25.');
    expect(check('10.00', max: 20).message, 'Table maximum is \$5.00.');
    expect(check('10.00', affordable: 20).message, 'Not enough bankroll for that bet.');
  });

  test('enforces configured smallest chip', () {
    expect(check('1.25', chip: 2).message, contains('\$0.50 chip increments'));
    expect(check('1.50', chip: 2).units, 6);
  });
}
