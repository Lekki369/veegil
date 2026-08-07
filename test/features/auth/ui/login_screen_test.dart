import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/security/session_end_reason.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/session_end_reason_provider.dart';
import 'package:veegil/features/auth/ui/login_screen.dart';
import 'package:veegil/features/auth/ui/session_ended_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<ProviderContainer> pumpLoginScreen(
    WidgetTester tester,
    SessionEndReason? reason,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authNotifierProvider.overrideWith(SignedOutAuthNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    if (reason != null) {
      container.read(sessionEndReasonProvider.notifier).record(reason);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    return container;
  }

  group('LoginScreen without a session end reason', () {
    testWidgets('renders the login form', (tester) async {
      await pumpLoginScreen(tester, null);

      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('does not show the session ended sheet', (tester) async {
      await pumpLoginScreen(tester, null);

      expect(find.byType(SessionEndedSheet), findsNothing);
    });
  });

  group('LoginScreen with a session end reason', () {
    for (final reason in SessionEndReason.values) {
      testWidgets('shows the session ended sheet for ${reason.name}', (tester) async {
        await pumpLoginScreen(tester, reason);

        expect(find.byType(SessionEndedSheet), findsOneWidget);
        expect(find.text(reason.title), findsOneWidget);
        expect(find.text(reason.description), findsOneWidget);
      });
    }

    testWidgets('keeps the login form behind the sheet', (tester) async {
      await pumpLoginScreen(tester, SessionEndReason.idleTimeout);

      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('clears the reason once the sheet has been shown', (tester) async {
      final container = await pumpLoginScreen(
        tester,
        SessionEndReason.tokenRejected,
      );

      expect(container.read(sessionEndReasonProvider), isNull);
    });

    testWidgets('dismisses the sheet when log in again is tapped', (tester) async {
      await pumpLoginScreen(tester, SessionEndReason.absoluteTimeout);

      await tester.tap(find.text('Log In Again'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionEndedSheet), findsNothing);
      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('does not show the sheet again when the screen rebuilds', (tester) async {
      await pumpLoginScreen(tester, SessionEndReason.idleTimeout);

      await tester.tap(find.text('Log In Again'));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Don't have an account? Sign Up"));
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsOneWidget);
      expect(find.byType(SessionEndedSheet), findsNothing);
    });

    testWidgets('shows the sheet once when a new reason is recorded', (tester) async {
      final container = await pumpLoginScreen(
        tester,
        SessionEndReason.idleTimeout,
      );

      await tester.tap(find.text('Log In Again'));
      await tester.pumpAndSettle();

      container
          .read(sessionEndReasonProvider.notifier)
          .record(SessionEndReason.tokenRejected);
      await tester.pumpAndSettle();

      expect(find.byType(SessionEndedSheet), findsOneWidget);
      expect(find.text(SessionEndReason.tokenRejected.title), findsOneWidget);
      expect(container.read(sessionEndReasonProvider), isNull);
    });
  });
}

class SignedOutAuthNotifier extends AuthNotifier {
  @override
  Future<UserModel?> build() async => null;
}
