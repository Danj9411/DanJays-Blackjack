import 'package:danjays_blackjack_app/widgets/hand_result_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('main-hand net results show amounts and preserve result colors', (tester) async {
    const cases = [
      (20, '+\$5.00', Color(0xFF8FE1A3)),
      (-10, '-\$2.50', Color(0xFFFFB4AB)),
      (0, '\$0.00', Color(0xFFFFD66D)),
      (30, '+\$7.50', Color(0xFF8FE1A3)),
    ];
    for (final (netUnits, expected, color) in cases) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: HandResultLabel(netUnits: netUnits),
      )));
      final label = tester.widget<Text>(
        find.byKey(const ValueKey('settled-hand-result')));
      expect(label.data, expected);
      expect(label.style?.color, color);
      expect(find.textContaining('Win!'), findsNothing);
      expect(find.textContaining('Loss'), findsNothing);
      expect(find.textContaining('Push'), findsNothing);
      expect(find.textContaining('Blackjack!'), findsNothing);
    }
  });
}
