import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veegil/core/models/pagination/paginated_response.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';
import 'package:veegil/features/transactions/models/transaction_model.dart';
import 'package:veegil/features/transactions/providers/transactions_pagination_provider.dart';

final fakeTransactionsStateProvider = Provider<PaginatedState<TransactionModel>>(
  (ref) => const PaginatedState<TransactionModel>(items: []),
);

final fakeTransactionsErrorProvider = Provider<Object?>((ref) => null);

class FakeTransactionsPaginationNotifier
    extends TransactionsPaginationNotifier {
  final List<int> requestedPages = [];

  @override
  Future<PaginatedState<TransactionModel>> build() async {
    final error = ref.read(fakeTransactionsErrorProvider);
    if (error != null) throw error;
    return ref.read(fakeTransactionsStateProvider);
  }

  @override
  Future<PaginatedResponse<TransactionModel>> fetchPage(int page) async {
    requestedPages.add(page);
    return PaginatedResponse<TransactionModel>.empty();
  }
}
