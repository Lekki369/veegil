import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';
import 'package:veegil/features/home/ui/dashboard_chart_card.dart';
import 'package:veegil/features/transactions/models/transaction_model.dart';
import 'package:veegil/features/transactions/models/transaction_type.dart';
import 'package:veegil/features/transactions/providers/transactions_pagination_provider.dart';

void main() {
  TransactionModel transaction({
    required TransactionType type,
    required double amount,
    String? note,
  }) {
    return TransactionModel(
      id: 'tx_${note}_$amount',
      type: type,
      amount: Money.fromDouble(amount),
      phoneNumber: '08100177435',
      balance: Money.fromDouble(5000),
      note: note,
      created: DateTime(2026, 1, 1),
    );
  }

  Future<void> pumpChart(
    WidgetTester tester,
    List<TransactionModel> transactions,
  ) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsPaginationProvider.overrideWith(
            () => FakeTransactionsPagination(
              PaginatedState<TransactionModel>(items: transactions),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DashboardChartCard()),
        ),
      ),
    );
  }

  group('DashboardChartCard deposit and withdrawal semantics', () {
    testWidgets('labels the two slices Deposits and Withdrawals', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Deposits'), findsOneWidget);
      expect(find.text('Withdrawals'), findsOneWidget);
    });

    testWidgets('sums only deposits into the deposit total', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.credit, amount: 3000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦8,000.00'), findsOneWidget);
    });

    testWidgets('excludes transfers from both totals', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
        transaction(type: TransactionType.debit, amount: 900, note: 'transfer_out'),
        transaction(type: TransactionType.credit, amount: 700, note: 'transfer_in'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦5,000.00'), findsOneWidget);
      expect(find.text('₦1,000.00'), findsOneWidget);
      expect(find.textContaining('900'), findsNothing);
      expect(find.textContaining('700'), findsNothing);
    });

    testWidgets('reports nothing to plot when only transfers exist', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.debit, amount: 900, note: 'transfer_out'),
        transaction(type: TransactionType.credit, amount: 700, note: 'transfer_in'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('No deposits or withdrawals yet.'), findsOneWidget);
      expect(find.text('Deposits'), findsNothing);
    });

    testWidgets('reports nothing to plot when there are no transactions', (tester) async {
      await pumpChart(tester, []);
      await tester.pumpAndSettle();

      expect(find.text('No deposits or withdrawals yet.'), findsOneWidget);
    });

    testWidgets('tolerates a null note', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: null),
        transaction(type: TransactionType.credit, amount: 2000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦2,000.00'), findsOneWidget);
    });

    testWidgets('renders a single-sided chart when there are no withdrawals', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Deposits'), findsOneWidget);
      expect(find.text('₦0.00'), findsOneWidget);
    });
  });
}

class FakeTransactionsPagination extends TransactionsPaginationNotifier {
  FakeTransactionsPagination(this._state);

  final PaginatedState<TransactionModel> _state;

  @override
  Future<PaginatedState<TransactionModel>> build() async => _state;
}
