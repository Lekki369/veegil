import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_charts/material_charts.dart';
import '../../transactions/models/transaction_type.dart';
import '../../transactions/providers/transactions_pagination_provider.dart';

class DashboardChartCard extends ConsumerWidget {
  const DashboardChartCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsState = ref.watch(transactionsPaginationProvider);

    return transactionsState.maybeWhen(
      data: (paginatedState) {
        final transactions = paginatedState.items;
        if (transactions.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No transactions yet')),
            ),
          );
        }

        double totalIncome = 0;
        double totalExpense = 0;

        for (final tx in transactions) {
          if (tx.type == TransactionType.credit) {
            totalIncome += tx.amount.asDouble;
          } else if (tx.type == TransactionType.debit) {
            totalExpense += tx.amount.asDouble;
          }
        }

        final grossVolume = totalIncome + totalExpense;
        if (grossVolume == 0) return const SizedBox.shrink();

        final incomePercent = (totalIncome / grossVolume) * 100;
        final expensePercent = (totalExpense / grossVolume) * 100;

        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                MaterialPieChart(
                  padding: EdgeInsets.zero,
                  interactive: false,
                  data: [
                    PieChartData(
                      value: incomePercent,
                      label: 'Income',
                      color: Colors.greenAccent,
                    ),
                    PieChartData(
                      value: expensePercent,
                      label: 'Expense',
                      color: Colors.blueAccent,
                    ),
                  ],
                  width: 100,
                  height: 100,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Income: ₦${totalIncome.toStringAsFixed(2)}',
                           style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('Expense: ₦${totalExpense.toStringAsFixed(2)}',
                           style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              ],
            ),
          ),
        );
      },
      orElse: () => const Card(
        child: SizedBox(height: 140, child: Center(child: CircularProgressIndicator.adaptive())),
      ),
    );
  }
}
