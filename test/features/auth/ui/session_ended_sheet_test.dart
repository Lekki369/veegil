import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/security/session_end_reason.dart';
import 'package:veegil/features/auth/ui/session_ended_sheet.dart';

void main() {
  Future<void> pumpSheet(WidgetTester tester, SessionEndReason reason) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SessionEndedSheet(reason: reason)),
      ),
    );
  }

  Future<void> pumpSheetAsModal(
    WidgetTester tester,
    SessionEndReason reason,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                isDismissible: false,
                enableDrag: false,
                builder: (_) => SessionEndedSheet(reason: reason),
              ),
              child: const Text('open the sheet'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open the sheet'));
    await tester.pumpAndSettle();
  }

  group('SessionEndedSheet', () {
    for (final reason in SessionEndReason.values) {
      testWidgets('shows the ${reason.name} title', (tester) async {
        await pumpSheet(tester, reason);

        expect(find.text(reason.title), findsOneWidget);
      });

      testWidgets('shows the ${reason.name} description', (tester) async {
        await pumpSheet(tester, reason);

        expect(find.text(reason.description), findsOneWidget);
      });

      testWidgets('offers a log in again button for ${reason.name}', (tester) async {
        await pumpSheet(tester, reason);

        expect(find.widgetWithText(FilledButton, 'Log In Again'), findsOneWidget);
      });
    }

    testWidgets('shows only the title of the reason it was given', (tester) async {
      await pumpSheet(tester, SessionEndReason.idleTimeout);

      expect(find.text(SessionEndReason.idleTimeout.title), findsOneWidget);
      expect(find.text(SessionEndReason.absoluteTimeout.title), findsNothing);
      expect(find.text(SessionEndReason.tokenRejected.title), findsNothing);
    });

    testWidgets('marks the title as a header for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSheet(tester, SessionEndReason.tokenRejected);

      expect(
        find.bySemanticsLabel(SessionEndReason.tokenRejected.title),
        findsOneWidget,
      );

      handle.dispose();
    });
  });

  group('SessionEndedSheet dismissal', () {
    for (final reason in SessionEndReason.values) {
      testWidgets('pops itself when log in again is tapped for ${reason.name}', (tester) async {
        await pumpSheetAsModal(tester, reason);

        expect(find.text(reason.title), findsOneWidget);

        await tester.tap(find.text('Log In Again'));
        await tester.pumpAndSettle();

        expect(find.byType(SessionEndedSheet), findsNothing);
        expect(find.text('open the sheet'), findsOneWidget);
      });
    }
  });
}
