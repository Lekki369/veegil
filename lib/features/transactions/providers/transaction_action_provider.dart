import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/exceptions/api_exception.dart';
import '../../auth/providers/auth_providers.dart';
import '../repositories/transaction_repository.dart';
import 'transaction_repository_provider.dart';

final transactionActionProvider =
    AsyncNotifierProvider.autoDispose<TransactionActionNotifier, void>(
  TransactionActionNotifier.new,
);

class TransactionActionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
  }

  Future<void> executeDeposit({required double amount}) {
    return _execute((repository) => repository.deposit(amount: amount));
  }

  Future<void> executeTransfer({
    required String phoneNumber,
    required double amount,
  }) {
    return _execute(
      (repository) => repository.transfer(
        phoneNumber: phoneNumber,
        amount: amount,
      ),
    );
  }

  Future<void> executeWithdraw({required double amount}) {
    return _execute((repository) => repository.withdraw(amount: amount));
  }

  Future<void> _execute(
    Future<void> Function(TransactionRepository repository) action,
  ) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      try {
        await action(repository);
      } on ApiException catch (e) {
        _reconcileBalance(e);
        rethrow;
      }
    });
  }

  void _reconcileBalance(ApiException error) {
    final balance = error.balance;
    if (balance == null) return;

    ref.read(authNotifierProvider.notifier).syncBalance(balance);
  }
}
