import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../auth/providers/auth_providers.dart';
import '../../transactions/ui/deposit_bottom_sheet.dart';
import '../../transactions/ui/withdraw_bottom_sheet.dart';
import '../../transactions/ui/transfer_bottom_sheet.dart';
import '../../transactions/ui/transaction_list_section.dart';
import '../providers/balance_obfuscation_provider.dart';
import 'dashboard_chart_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final isObfuscated = ref.watch(balanceObfuscationProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Veegil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(authNotifierProvider.future),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                authState.when(
                  data: (user) {
                    if (user == null) return const SizedBox.shrink();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Balance',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    isObfuscated
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    size: 20,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                  tooltip: isObfuscated
                                      ? 'Show balance'
                                      : 'Hide balance',
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    ref
                                        .read(
                                          balanceObfuscationProvider.notifier,
                                        )
                                        .toggle();
                                  },
                                ),
                              ],
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Semantics(
                                label: isObfuscated
                                    ? 'Balance hidden'
                                    : 'Balance ${user.balance.formatted()}',
                                excludeSemantics: true,
                                child: Text(
                                  isObfuscated
                                      ? '****'
                                      : user.balance.formatted(),
                                  key: ValueKey<bool>(isObfuscated),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  loading: () => const Card(
                    child: SizedBox(
                      height: 100,
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ),
                  ),
                  error: (e, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Error: $e'),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => const WithdrawBottomSheet(),
                          );
                        },
                        icon: const Icon(Icons.arrow_downward),
                        label: const Text('Withdraw'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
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

                const DashboardChartCard(),

                const SizedBox(height: 24),

                const TransactionListSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
