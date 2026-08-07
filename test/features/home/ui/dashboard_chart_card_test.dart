import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_charts/material_charts.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';
import 'package:veegil/features/home/ui/chart_legend_entry.dart';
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

  group('DashboardChartCard slice semantics', () {
    testWidgets('labels the three slices Deposits, Withdrawals and Transfers', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
        transaction(type: TransactionType.debit, amount: 900, note: 'transfer_out'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Deposits'), findsOneWidget);
      expect(find.text('Withdrawals'), findsOneWidget);
      expect(find.text('Transfers'), findsOneWidget);
    });

    testWidgets('sums only deposits into the deposit total', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.credit, amount: 3000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦8,000.00'), findsOneWidget);
    });

    testWidgets('includes all three categories when deposits, withdrawals and transfers are all present', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
        transaction(type: TransactionType.debit, amount: 900, note: 'transfer_out'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Deposits'), findsOneWidget);
      expect(find.text('Withdrawals'), findsOneWidget);
      expect(find.text('Transfers'), findsOneWidget);
      expect(find.text('₦5,000.00'), findsOneWidget);
      expect(find.text('₦1,000.00'), findsOneWidget);
      expect(find.text('₦900.00'), findsOneWidget);

      final entries = tester
          .widgetList<ChartLegendEntry>(find.byType(ChartLegendEntry))
          .toList();
      expect(entries.length, 3);

      final colorScheme =
          Theme.of(tester.element(find.byType(DashboardChartCard))).colorScheme;
      expect(entries[0].color, colorScheme.primary);
      expect(entries[1].color, colorScheme.tertiary);
      expect(entries[2].color, colorScheme.secondary);
    });

    testWidgets('plots transfers alone when there are only transfers', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.debit, amount: 900, note: 'transfer_out'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('No transactions to display yet.'), findsNothing);
      expect(find.text('Transfers'), findsOneWidget);
      expect(find.text('₦900.00'), findsOneWidget);
    });

    testWidgets('leaves transfers in out of every slice', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.credit, amount: 700, note: 'transfer_in'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦5,000.00'), findsOneWidget);
      expect(find.textContaining('700'), findsNothing);
    });

    testWidgets('reports nothing to plot when there are no transactions', (tester) async {
      await pumpChart(tester, []);
      await tester.pumpAndSettle();

      expect(find.text('No transactions to display yet.'), findsOneWidget);
    });

    testWidgets('tolerates a null note', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: null),
        transaction(type: TransactionType.credit, amount: 2000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('₦2,000.00'), findsOneWidget);
    });

    testWidgets('renders a single-sided chart when there are no withdrawals or transfers', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Deposits'), findsOneWidget);
      expect(find.text('Withdrawals'), findsOneWidget);
      expect(find.text('Transfers'), findsOneWidget);
      expect(find.text('₦0.00'), findsNWidgets(2));
    });
  });

  group('DashboardChartCard chart chrome', () {
    Future<PieChartStyle> pumpAndReadStyle(WidgetTester tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
      ]);
      await tester.pumpAndSettle();

      return tester.widget<MaterialPieChart>(find.byType(MaterialPieChart)).style;
    }

    testWidgets('suppresses the package legend', (tester) async {
      final style = await pumpAndReadStyle(tester);

      expect(style.showLegend, isFalse);
    });

    testWidgets('suppresses the slice labels and values', (tester) async {
      final style = await pumpAndReadStyle(tester);

      expect(style.showLabels, isFalse);
      expect(style.showValues, isFalse);
    });

    testWidgets('suppresses the connector lines', (tester) async {
      final style = await pumpAndReadStyle(tester);

      expect(style.showConnectorLines, isFalse);
    });

    testWidgets('lets the card surface show through the chart background', (tester) async {
      final style = await pumpAndReadStyle(tester);

      expect(style.backgroundColor, Colors.transparent);
    });

    testWidgets('renders the three legend rows the card owns', (tester) async {
      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
        transaction(type: TransactionType.debit, amount: 500, note: 'transfer_out'),
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(ChartLegendEntry), findsNWidgets(3));

      final entries = tester
          .widgetList<ChartLegendEntry>(find.byType(ChartLegendEntry))
          .toList();
      expect(entries.map((entry) => entry.label), ['Deposits', 'Withdrawals', 'Transfers']);
      expect(entries.map((entry) => entry.amount), [
        Money.fromDouble(5000),
        Money.fromDouble(1000),
        Money.fromDouble(500),
      ]);
    });

    testWidgets('renders no chart chrome at all when there is nothing to plot',
        (tester) async {
      await pumpChart(tester, []);
      await tester.pumpAndSettle();

      expect(find.byType(MaterialPieChart), findsNothing);
      expect(find.byType(ChartLegendEntry), findsNothing);
    });

    testWidgets('does not overflow the legend area at an iPhone-size width',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;

      await pumpChart(tester, [
        transaction(type: TransactionType.credit, amount: 5000, note: 'deposit'),
        transaction(type: TransactionType.debit, amount: 1000, note: 'withdrawal'),
      ]);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      addTearDown(() => tester.takeException());

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}

class FakeTransactionsPagination extends TransactionsPaginationNotifier {
  FakeTransactionsPagination(this._state);

  final PaginatedState<TransactionModel> _state;

  @override
  Future<PaginatedState<TransactionModel>> build() async => _state;
}
