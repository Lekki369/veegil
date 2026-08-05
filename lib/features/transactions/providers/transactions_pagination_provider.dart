import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/pagination/paginated_response.dart';
import '../../../core/providers/pagination_notifier.dart';
import '../../../core/providers/session_keep_alive_ref.dart';
import '../models/transaction_model.dart';
import 'transaction_repository_provider.dart';

final transactionsPaginationProvider = AsyncNotifierProvider.autoDispose<
    TransactionsPaginationNotifier, List<TransactionModel>>(
  TransactionsPaginationNotifier.new,
);

class TransactionsPaginationNotifier 
    extends PaginationNotifier<TransactionModel, TransactionModel> {
  
  final int _limit = 50;
  late final dynamic _repository; // Typed as TransactionRepository

  @override
  Future<List<TransactionModel>> build() {
    _repository = ref.watch(transactionRepositoryProvider);
    ref.keepAliveForSession();
    return super.build();
  }

  @override
  Future<PaginatedResponse<TransactionModel>> fetchPage(int page) async {
    final offset = (page - 1) * _limit;
    
    final response = await _repository.dio.get(
      '/transactions',
      queryParameters: {'limit': _limit, 'offset': offset},
    );

    return PaginatedResponse.fromVeegil(
      response.data,
      TransactionModel.fromJson,
    );
  }

  @override
  TransactionModel mapItem(TransactionModel item) => item;
}
