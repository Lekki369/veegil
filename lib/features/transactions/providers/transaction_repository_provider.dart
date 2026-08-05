import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/transaction_repository.dart';
import '../../../core/storage/local_transaction_cache.dart';
import '../../../features/auth/providers/auth_providers.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  final cache = LocalTransactionCache();
  return TransactionRepository(dio, cache);
});
