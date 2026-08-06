import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';
import 'package:veegil/features/transactions/models/transaction_model.dart';
import 'package:veegil/features/transactions/models/transaction_type.dart';
import 'package:veegil/features/transactions/providers/transactions_pagination_provider.dart';
import 'package:veegil/features/transactions/ui/transaction_list_section.dart';

import '../../../support/fake_transactions_pagination_notifier.dart';

void main() {
  TransactionModel transaction(String id) {
    return TransactionModel(
      id: id,
      type: TransactionType.credit,
      amount: Money.fromDouble(100),
      phoneNumber: '08012345678',
      balance: Money.fromDouble(1000),
      note: 'deposit',
      created: DateTime(2026, 1, 15),
    );
  }

  Future<void> pumpSection(
    WidgetTester tester, {
    PaginatedState<TransactionModel>? state,
    Object? error,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          fakeTransactionsStateProvider.overrideWithValue(
            state ?? const PaginatedState<TransactionModel>(items: []),
          ),
          fakeTransactionsErrorProvider.overrideWithValue(error),
          transactionsPaginationProvider.overrideWith(
            FakeTransactionsPaginationNotifier.new,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: TransactionListSection()),
          ),
        ),
      ),
    );
  }

  group('TransactionListSection accessibility', () {
    testWidgets('announces the load more button by what it loads',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(
        tester,
        state: PaginatedState<TransactionModel>(
          items: [transaction('tx_1')],
          hasMore: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Load more transactions'), findsOneWidget);

      handle.dispose();
    });

    testWidgets('announces the retry button by what it retries', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(tester, error: 'network unreachable');
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('Retry loading transactions'),
        findsOneWidget,
      );

      handle.dispose();
    });

    testWidgets('marks the section title as a header', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(tester);
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('Recent Transactions')),
        matchesSemantics(label: 'Recent Transactions', isHeader: true),
      );

      handle.dispose();
    });

    testWidgets('labels the in-flight next page spinner', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(
        tester,
        state: PaginatedState<TransactionModel>(
          items: [transaction('tx_1')],
          hasMore: true,
          isFetchingMore: true,
        ),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel('Loading more transactions'),
        findsOneWidget,
      );

      handle.dispose();
    });

    testWidgets('leaves no unlabelled button in the error card', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(tester, error: 'network unreachable');
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Retry'), findsNothing);

      handle.dispose();
    });
  });

  group('TransactionListSection empty state', () {
    testWidgets('renders the empty state when there are no transactions',
        (tester) async {
      await pumpSection(tester);
      await tester.pumpAndSettle();

      expect(find.text('No Transactions Yet'), findsOneWidget);
    });

    testWidgets('hides the load more button when there is no next page',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSection(
        tester,
        state: PaginatedState<TransactionModel>(items: [transaction('tx_1')]),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Load more transactions'), findsNothing);

      handle.dispose();
    });
  });
}
