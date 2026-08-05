import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../auth/providers/auth_providers.dart';
import '../../transactions/ui/deposit_bottom_sheet.dart';
import '../../transactions/ui/transfer_bottom_sheet.dart';
import 'dashboard_chart_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Veegil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Balance card
              authState.when(
                data: (user) {
                  if (user == null) return const SizedBox.shrink();
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Balance',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            user.balance.formatted(),
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                loading: () => const Card(
                  child: SizedBox(height: 100, child: Center(child: CircularProgressIndicator.adaptive())),
                ),
                error: (e, _) => Card(child: Padding(padding: const EdgeInsets.all(20), child: Text('Error: $e'))),
              ),

              const SizedBox(height: 16),

              // Quick actions
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => const DepositBottomSheet(),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Deposit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => const TransferBottomSheet(),
                        );
                      },
                      icon: const Icon(Icons.send),
                      label: const Text('Transfer'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Chart
              const DashboardChartCard(),
            ],
          ),
        ),
      ),
    );
  }
}
