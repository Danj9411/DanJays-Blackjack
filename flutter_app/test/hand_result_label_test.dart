import 'package:danjays_blackjack_app/widgets/hand_result_label.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('net outcomes use clear per-hand messages', () {
    expect(HandResultLabel.resultText(WagerOutcome.win, 20), 'Win! +\$5.00');
    expect(HandResultLabel.resultText(WagerOutcome.loss, -20), 'Loss -\$5.00');
    expect(HandResultLabel.resultText(WagerOutcome.push, 0), 'Push \$0.00');
    expect(HandResultLabel.resultText(WagerOutcome.blackjack, 30), 'Blackjack! +\$7.50');
  });
}
