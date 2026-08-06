import 'package:flutter/material.dart';
import 'financial_colors.dart';

class AppTheme {
  const AppTheme._();

  static const Color _seed = Color(0xFF5B3FBF);

  static ThemeData light() => _build(Brightness.light, FinancialColors.light);

  static ThemeData dark() => _build(Brightness.dark, FinancialColors.dark);

  static ThemeData _build(Brightness brightness, FinancialColors financial) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      extensions: [financial],
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
