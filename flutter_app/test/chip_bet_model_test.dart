import 'package:danjays_blackjack_app/local/chip_bet_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chip options scale with the configured smallest chip', () {
    expect(ChipBetModel.denominations(1), [1, 2, 4, 20]);
    expect(ChipBetModel.denominations(2), [2, 4, 8, 40]);
  });

  test('chip additions respect bankroll and maximum bet', () {
    expect(ChipBetModel.addChip(5, 4, affordableUnits: 20, maximumUnits: 12), 9);
    expect(ChipBetModel.addChip(9, 4, affordableUnits: 20, maximumUnits: 12), isNull);
    expect(ChipBetModel.addChip(5, 20, affordableUnits: 20, maximumUnits: null), isNull);
  });

  test('invalid chip and negative current bet cannot be added', () {
    expect(ChipBetModel.addChip(-1, 1, affordableUnits: 100, maximumUnits: null), isNull);
    expect(ChipBetModel.addChip(0, 0, affordableUnits: 100, maximumUnits: null), isNull);
  });
}
