import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'transaction_repository_provider.dart';

final transactionActionProvider =
    AsyncNotifierProvider.autoDispose<TransactionActionNotifier, void>(
  TransactionActionNotifier.new,
);

class TransactionActionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
  }

  Future<void> executeDeposit({required double amount}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.deposit(amount: amount);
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

  Future<void> executeWithdraw({required double amount}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.withdraw(amount: amount);
    });
  }
}
