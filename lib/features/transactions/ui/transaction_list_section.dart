import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/transactions_pagination_provider.dart';
import 'transaction_empty_state.dart';
import 'transaction_tile.dart';

class TransactionListSection extends ConsumerWidget {
  const TransactionListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsState = ref.watch(transactionsPaginationProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Semantics(
            header: true,
            child: Text(
              'Recent Transactions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        transactionsState.when(
          data: (paginatedState) {
            if (paginatedState.items.isEmpty) {
              return const TransactionEmptyState();
            }
            return Column(
              children: [
                ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: paginatedState.items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    return TransactionTile(
                      transaction: paginatedState.items[index],
                    );
                  },
                ),
                if (paginatedState.hasMore)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: paginatedState.isFetchingMore
                        ? const Center(
                            child: CircularProgressIndicator.adaptive(
                              semanticsLabel: 'Loading more transactions',
                            ),
                          )
                        : TextButton(
                            onPressed: () {
                              ref
                                  .read(transactionsPaginationProvider.notifier)
                                  .fetchNextPage();
                            },
                            child: const Text(
                              'Load More',
                              semanticsLabel: 'Load more transactions',
                            ),
                          ),
                  ),
              ],
            );
          },
          loading: () => const SizedBox(
            height: 120,
            child: Center(
              child: CircularProgressIndicator.adaptive(
                semanticsLabel: 'Loading transactions',
              ),
            ),
          ),
          error: (e, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Failed to load transactions',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(transactionsPaginationProvider),
                    child: const Text(
                      'Retry',
                      semanticsLabel: 'Retry loading transactions',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
