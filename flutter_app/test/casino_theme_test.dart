import 'package:danjays_blackjack_app/theme/casino_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('classic palette preserves existing welcome-screen colors', () {
    const palette = CasinoPalette.classicGreen;
    expect(palette.seed, const Color(0xFF176B42));
    expect(palette.tableBackground, const Color(0xFF103D2B));
    expect(palette.accent, const Color(0xFFD4AF37));
  });

  test('casino theme uses a dark color scheme', () {
    final theme = CasinoTheme.dark();
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.brightness, Brightness.dark);
  });

  test('another palette can be supplied without changing theme code', () {
    const palette = CasinoPalette(
      seed: Color(0xFF123456),
      tableBackground: Color(0xFF234567),
      accent: Color(0xFF345678),
    );
    final theme = CasinoTheme.dark(palette: palette);
    expect(theme.colorScheme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, isNot(CasinoTheme.dark().colorScheme.primary));
  });
}
