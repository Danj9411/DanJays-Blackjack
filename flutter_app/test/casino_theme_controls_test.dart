import 'package:danjays_blackjack_app/theme/casino_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('default button families inherit casino gold', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: CasinoTheme.dark(),
      home: Scaffold(body: Builder(builder: (context) {
        final theme = Theme.of(context);
        final gold = CasinoPalette.classicGreen.accent;
        expect(theme.colorScheme.primary, gold);
        expect(theme.colorScheme.secondary, gold);
        expect(theme.filledButtonTheme.style?.backgroundColor?.resolve({}), gold);
        expect(theme.filledButtonTheme.style?.foregroundColor?.resolve({}),
          const Color(0xFF123526));
        expect(theme.outlinedButtonTheme.style?.foregroundColor?.resolve({}), gold);
        expect(theme.textButtonTheme.style?.foregroundColor?.resolve({}), gold);
        expect(theme.inputDecorationTheme.focusedBorder?.borderSide.color, gold);
        return Column(children: [
          FilledButton(onPressed: () {}, child: const Text('Next Round')),
          OutlinedButton(onPressed: () {}, child: const Text('Insurance')),
          TextButton(onPressed: () {}, child: const Text('Clear Bet')),
        ]);
      })),
    ));
    expect(find.text('Next Round'), findsOneWidget);
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('Clear Bet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
