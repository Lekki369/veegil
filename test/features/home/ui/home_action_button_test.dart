import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/theme/app_theme.dart';
import 'package:veegil/features/home/ui/home_action_button.dart';

void main() {
  Future<void> pumpButton(
    WidgetTester tester, {
    IconData icon = Icons.add,
    String label = 'Deposit',
    bool isPrimary = false,
    VoidCallback? onPressed,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HomeActionButton(
            icon: icon,
            label: label,
            isPrimary: isPrimary,
            onPressed: onPressed ?? () {},
          ),
        ),
      ),
    );
  }

  Future<void> pumpActionRow(WidgetTester tester) {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: HomeActionButton(
                    isPrimary: true,
                    icon: Icons.add,
                    label: 'Deposit',
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: HomeActionButton(
                    icon: Icons.arrow_downward,
                    label: 'Withdraw',
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: HomeActionButton(
                    icon: Icons.send,
                    label: 'Transfer',
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color? resolvedBackground(WidgetTester tester) {
    final finder = find.byType(FilledButton);
    return tester
        .widget<FilledButton>(finder)
        .defaultStyleOf(tester.element(finder))
        .backgroundColor
        ?.resolve(const <WidgetState>{});
  }

  ColorScheme schemeOf(WidgetTester tester) {
    return Theme.of(tester.element(find.byType(HomeActionButton))).colorScheme;
  }

  group('HomeActionButton content', () {
    testWidgets('renders the icon and the label', (tester) async {
      await pumpButton(tester, icon: Icons.arrow_downward, label: 'Withdraw');

      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
    });

    testWidgets('invokes onPressed when tapped', (tester) async {
      var taps = 0;
      await pumpButton(tester, onPressed: () => taps++);

      await tester.tap(find.byType(HomeActionButton));
      await tester.pump();

      expect(taps, 1);
    });
  });

  group('HomeActionButton emphasis', () {
    testWidgets('fills with the primary colour when it is primary', (tester) async {
      await pumpButton(tester, isPrimary: true);

      expect(resolvedBackground(tester), schemeOf(tester).primary);
    });

    testWidgets('falls back to the tonal filled button', (tester) async {
      await pumpButton(tester);

      expect(resolvedBackground(tester), schemeOf(tester).secondaryContainer);
    });
  });

  group('HomeActionButton in the home action row', () {
    testWidgets('caps the Withdraw label at a single ellipsised line', (tester) async {
      await pumpActionRow(tester);

      final label = tester.widget<Text>(find.text('Withdraw'));
      expect(label.maxLines, 1);
      expect(label.overflow, TextOverflow.ellipsis);
    });

    testWidgets('holds the Withdraw label to one line of text', (tester) async {
      await pumpActionRow(tester);

      final withdraw = tester.renderObject<RenderParagraph>(
        find.text('Withdraw'),
      );
      final transfer = tester.renderObject<RenderParagraph>(
        find.text('Transfer'),
      );

      expect(withdraw.size.height, transfer.size.height);
      expect(withdraw.size.height, lessThan(28));
    });

    testWidgets('gives each of the three buttons a third of the row without overflowing', (tester) async {
      await pumpActionRow(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(HomeActionButton), findsNWidgets(3));
      expect(
        tester.getSize(find.byType(HomeActionButton).at(0)),
        const Size(115, 76),
      );
      expect(
        tester.getSize(find.byType(HomeActionButton).at(1)),
        const Size(115, 76),
      );
      expect(
        tester.getSize(find.byType(HomeActionButton).at(2)),
        const Size(115, 76),
      );
    });
  });
}
