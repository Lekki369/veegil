import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/features/transactions/ui/transaction_empty_state.dart';

void main() {
  Future<void> pumpEmptyState(WidgetTester tester) {
    return tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: TransactionEmptyState()),
      ),
    );
  }

  group('TransactionEmptyState', () {
    testWidgets('announces the heading and the explanation as one node',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpEmptyState(tester);

      expect(
        find.bySemanticsLabel(
          'No transactions yet. Your deposit, withdrawal, and transfer '
          'history will appear here once you start moving money.',
        ),
        findsOneWidget,
      );

      handle.dispose();
    });

    testWidgets('keeps the decorative icon out of the semantics tree',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpEmptyState(tester);

      expect(find.bySemanticsLabel('No Transactions Yet'), findsNothing);

      handle.dispose();
    });

    testWidgets('still renders the visible heading and body copy',
        (tester) async {
      await pumpEmptyState(tester);

      expect(find.text('No Transactions Yet'), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    });
  });
}
