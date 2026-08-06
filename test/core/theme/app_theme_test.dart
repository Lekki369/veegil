import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/theme/app_theme.dart';
import 'package:veegil/core/theme/financial_colors.dart';

void main() {
  group('AppTheme', () {
    test('builds a light scheme', () {
      expect(AppTheme.light().colorScheme.brightness, Brightness.light);
    });

    test('builds a dark scheme', () {
      expect(AppTheme.dark().colorScheme.brightness, Brightness.dark);
    });

    test('enables Material 3 in both schemes', () {
      expect(AppTheme.light().useMaterial3, isTrue);
      expect(AppTheme.dark().useMaterial3, isTrue);
    });

    test('registers financial colors in both schemes', () {
      expect(
        AppTheme.light().extension<FinancialColors>(),
        FinancialColors.light,
      );
      expect(
        AppTheme.dark().extension<FinancialColors>(),
        FinancialColors.dark,
      );
    });

    test('uses distinct credit colors per brightness', () {
      final light = AppTheme.light().extension<FinancialColors>()!;
      final dark = AppTheme.dark().extension<FinancialColors>()!;

      expect(light.credit, isNot(dark.credit));
      expect(light.debit, isNot(dark.debit));
    });
  });

  group('FinancialColors', () {
    test('copyWith replaces only the named field', () {
      const original = FinancialColors.light;

      final updated = original.copyWith(credit: const Color(0xFF123456));

      expect(updated.credit, const Color(0xFF123456));
      expect(updated.debit, original.debit);
      expect(updated.creditContainer, original.creditContainer);
    });

    test('copyWith without arguments preserves every field', () {
      const original = FinancialColors.dark;

      expect(original.copyWith(), original);
    });

    test('lerp interpolates between two palettes', () {
      final midpoint = FinancialColors.light.lerp(FinancialColors.dark, 0.5);

      expect(midpoint, isNot(FinancialColors.light));
      expect(midpoint, isNot(FinancialColors.dark));
    });

    test('lerp at zero returns the starting palette', () {
      final start = FinancialColors.light.lerp(FinancialColors.dark, 0.0);

      expect(start, FinancialColors.light);
    });

    test('lerp ignores a foreign extension', () {
      expect(
        FinancialColors.light.lerp(null, 0.5),
        FinancialColors.light,
      );
    });

    testWidgets('of() reads the palette registered on the theme', (tester) async {
      late FinancialColors resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) {
              resolved = FinancialColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolved, FinancialColors.dark);
    });

    testWidgets('of() falls back to light when unregistered', (tester) async {
      late FinancialColors resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Builder(
            builder: (context) {
              resolved = FinancialColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolved, FinancialColors.light);
    });
  });
}
