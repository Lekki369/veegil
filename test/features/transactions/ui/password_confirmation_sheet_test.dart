import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/transactions/ui/password_confirmation_sheet.dart';

import '../../../support/fake_auth_notifier.dart';

void main() {
  final user = UserModel(
    phoneNumber: '08012345678',
    balance: Money.fromDouble(5000),
    created: DateTime(2026, 1, 1),
  );

  Future<FakeAuthNotifier> pumpSheet(
    WidgetTester tester, {
    bool passwordMatches = true,
    Object? verifyError,
    required List<bool> results,
  }) async {
    final notifier = FakeAuthNotifier(
      user,
      passwordMatches: passwordMatches,
      verifyError: verifyError,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authNotifierProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  results.add(
                    await PasswordConfirmationSheet.show(
                      context,
                      action: 'send ₦5,000.00',
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    return notifier;
  }

  group('PasswordConfirmationSheet', () {
    testWidgets('names the action it is confirming', (tester) async {
      await pumpSheet(tester, results: []);

      expect(find.text('Enter your password to send ₦5,000.00.'), findsOne);
    });

    testWidgets('returns true once the password is accepted', (tester) async {
      final results = <bool>[];
      final notifier = await pumpSheet(tester, results: results);

      await tester.enterText(find.byType(TextField), 'correct-horse');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(notifier.verifiedPasswords, ['correct-horse']);
      expect(results, [true]);
    });

    testWidgets('keeps the sheet open and explains a wrong password', (tester) async {
      final results = <bool>[];
      await pumpSheet(tester, passwordMatches: false, results: results);

      await tester.enterText(find.byType(TextField), 'wrong');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('That password is incorrect.'), findsOne);
      expect(results, isEmpty);
    });

    testWidgets('refuses to submit an empty password', (tester) async {
      final notifier = await pumpSheet(tester, results: []);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your password.'), findsOne);
      expect(notifier.verifiedPasswords, isEmpty);
    });

    testWidgets('surfaces a network failure without claiming the password was wrong', (tester) async {
      await pumpSheet(
        tester,
        verifyError: ApiException(message: 'No internet connection'),
        results: [],
      );

      await tester.enterText(find.byType(TextField), 'pw');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('No internet connection'), findsOne);
    });

    testWidgets('returns false when dismissed without confirming', (tester) async {
      final results = <bool>[];
      await pumpSheet(tester, results: results);

      Navigator.of(tester.element(find.byType(TextField))).pop();
      await tester.pumpAndSettle();

      expect(results, [false]);
    });

    testWidgets('obscures the password until the reveal is tapped', (tester) async {
      await pumpSheet(tester, results: []);

      expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
    });
  });
}
