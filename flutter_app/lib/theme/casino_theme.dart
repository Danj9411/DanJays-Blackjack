import 'package:material_ui/material_ui.dart';

/// Shared design values for the initial casino theme.
///
/// Keep visual choices here rather than scattering colors through screens.
/// Future themes can supply a different palette without changing game logic.
@immutable
class CasinoPalette {
  const CasinoPalette({
    required this.seed,
    required this.tableBackground,
    required this.accent,
  });

  final Color seed;
  final Color tableBackground;
  final Color accent;

  static const CasinoPalette classicGreen = CasinoPalette(
    seed: Color(0xFF176B42),
    tableBackground: Color(0xFF103D2B),
    accent: Color(0xFFD4AF37),
  );
}

/// Builds Material styling from a palette; does not affect game rules.
abstract final class CasinoTheme {
  static ThemeData dark({
    CasinoPalette palette = CasinoPalette.classicGreen,
  }) {
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.seed,
        brightness: Brightness.dark,
      ),
    );
  }
}
