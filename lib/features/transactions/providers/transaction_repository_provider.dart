import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/transaction_repository.dart';
import '../../../core/storage/local_transaction_cache.dart';
import '../../../features/auth/providers/auth_providers.dart';

/// Singleton cache — initialized once and reused.
final localTransactionCacheProvider = Provider<LocalTransactionCache>((ref) {
  final cache = LocalTransactionCache();
  // init() must be awaited before first use; we do this in main.dart's startup.
  return cache;
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  final cache = ref.watch(localTransactionCacheProvider);
  return TransactionRepository(dio, cache);
});

