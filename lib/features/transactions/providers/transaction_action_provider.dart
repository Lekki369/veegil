import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'transaction_repository_provider.dart';
import '../../auth/providers/auth_providers.dart';

final transactionActionProvider =
    AsyncNotifierProvider.autoDispose<TransactionActionNotifier, void>(
  TransactionActionNotifier.new,
);

class TransactionActionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // No-op — the notifier is idle until an action is triggered.
  }

  Future<void> executeDeposit({required double amount}) async {
    state = const AsyncLoading();
    
    // Optimistic UI Update
    final authNotifier = ref.read(authNotifierProvider.notifier);
    authNotifier.updateBalanceLocally(amount);

    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      try {
        await repository.deposit(amount: amount);
      } catch (e) {
        // Revert on error
        authNotifier.updateBalanceLocally(-amount);
        rethrow;
      }
    });
  }

  Future<void> executeTransfer({
    required String phoneNumber,
    required double amount,
  }) async {
    state = const AsyncLoading();
    
    // Optimistic UI Update
    final authNotifier = ref.read(authNotifierProvider.notifier);
    authNotifier.updateBalanceLocally(-amount);

    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      try {
        await repository.transfer(phoneNumber: phoneNumber, amount: amount);
      } catch (e) {
        // Revert on error
        authNotifier.updateBalanceLocally(amount);
        rethrow;
      }
    });
  }
}

