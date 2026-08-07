import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_charts/material_charts.dart';
import '../../../core/models/money.dart';
import '../../transactions/providers/transactions_pagination_provider.dart';
import 'chart_legend_entry.dart';

class DashboardChartCard extends ConsumerWidget {
  const DashboardChartCard({super.key});

  static const String depositNote = 'deposit';
  static const String withdrawalNote = 'withdrawal';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsState = ref.watch(transactionsPaginationProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return transactionsState.maybeWhen(
      data: (paginatedState) {
        var depositMinorUnits = 0;
        var withdrawalMinorUnits = 0;

        for (final transaction in paginatedState.items) {
          switch (transaction.note) {
            case depositNote:
              depositMinorUnits += transaction.amount.minorUnits;
            case withdrawalNote:
              withdrawalMinorUnits += transaction.amount.minorUnits;
          }
        }

        final deposits = Money(depositMinorUnits);
        final withdrawals = Money(withdrawalMinorUnits);
        final total = depositMinorUnits + withdrawalMinorUnits;

        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deposits & Withdrawals',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                if (total == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No deposits or withdrawals yet.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Semantics(
                        label:
                            'Deposits ${deposits.formatted()}, '
                            'withdrawals ${withdrawals.formatted()}',
                        child: MaterialPieChart(
                          padding: EdgeInsets.zero,
                          interactive: false,
                          data: [
                            PieChartData(
                              value: depositMinorUnits / total * 100,
                              label: 'Deposits',
                              color: colorScheme.primary,
                            ),
                            PieChartData(
                              value: withdrawalMinorUnits / total * 100,
                              label: 'Withdrawals',
                              color: colorScheme.tertiary,
                            ),
                          ],
                          width: 100,
                          height: 100,
                          style: const PieChartStyle(
                            showLegend: false,
                            showLabels: false,
                            showValues: false,
                            showConnectorLines: false,
                            backgroundColor: Colors.transparent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ChartLegendEntry(
                              color: colorScheme.primary,
                              label: 'Deposits',
                              amount: deposits,
                            ),
                            const SizedBox(height: 12),
                            ChartLegendEntry(
                              color: colorScheme.tertiary,
                              label: 'Withdrawals',
                              amount: withdrawals,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
      orElse: () => const Card(
        child: SizedBox(
          height: 140,
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
      ),
    );
  }
}
