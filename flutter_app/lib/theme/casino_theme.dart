import 'package:material_ui/material_ui.dart';

/// Shared design values for the initial casino theme.
/// Keep visual choices here so future table themes can replace the palette.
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

/// Centralized colors for all default Material controls. Explicitly styled
/// card/chip widgets retain their shapes and game-specific emphasis.
abstract final class CasinoTheme {
  static ThemeData dark({
    CasinoPalette palette = CasinoPalette.classicGreen,
  }) {
    const ink = Color(0xFF123526);
    const ivory = Color(0xFFF5EBD3);
    final gold = palette.accent;
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.seed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: gold,
      onPrimary: ink,
      secondary: gold,
      onSecondary: ink,
      surface: palette.tableBackground,
      onSurface: ivory,
      outline: gold,
    );
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.tableBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.tableBackground,
        foregroundColor: ivory,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
          disabledBackgroundColor: gold.withValues(alpha: 0.25),
          disabledForegroundColor: ivory.withValues(alpha: 0.45),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: gold,
          side: BorderSide(color: gold, width: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: gold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: ivory),
        floatingLabelStyle: TextStyle(color: gold),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: gold, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: gold.withValues(alpha: 0.65)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF263A32),
        contentTextStyle: const TextStyle(color: ivory),
        actionTextColor: gold,
      ),
    );
  }
}
