import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'transaction_repository_provider.dart';

final transactionActionProvider =
    AsyncNotifierProvider.autoDispose<TransactionActionNotifier, void>(
  TransactionActionNotifier.new,
);

class TransactionActionNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {
    // No-op — the notifier is idle until an action is triggered.
  }

  Future<void> executeDeposit({required double amount}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      // The Veegil API uses the same transfer endpoint structure.
      // Deposit goes to /accounts/deposit.
      await repository.transfer(phoneNumber: '', amount: amount);
    });
  }

  Future<void> executeTransfer({
    required String phoneNumber,
    required double amount,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.transfer(phoneNumber: phoneNumber, amount: amount);
    });
  }
}
