import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/pagination/paginated_response.dart';
import '../../../core/models/pagination/paginated_state.dart';
import '../../../core/providers/pagination_notifier.dart';
import '../../../core/providers/session_keep_alive_ref.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import 'transaction_repository_provider.dart';

final transactionsPaginationProvider = AsyncNotifierProvider.autoDispose<
    TransactionsPaginationNotifier, PaginatedState<TransactionModel>>(
  TransactionsPaginationNotifier.new,
);

class TransactionsPaginationNotifier
    extends PaginationNotifier<TransactionModel, TransactionModel> {
  final int _limit = 50;
  late TransactionRepository _repository;

  @override
  Future<PaginatedState<TransactionModel>> build() {
    _repository = ref.watch(transactionRepositoryProvider);
    ref.keepAliveForSession();
    return super.build();
  }

  @override
  Future<PaginatedResponse<TransactionModel>> fetchPage(int page) async {
    final offset = (page - 1) * _limit;
    return _repository.fetchTransactions(limit: _limit, offset: offset);
  }

  @override
  TransactionModel mapItem(TransactionModel item) => item;
}
