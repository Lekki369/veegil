import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/directory_user_model.dart';
import 'accounts_repository_provider.dart';

final directorySearchQueryProvider = NotifierProvider.autoDispose<DirectorySearchQueryNotifier, String>(DirectorySearchQueryNotifier.new);

class DirectorySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String query) {
    state = query;
  }
}

final _directoryListCacheProvider = FutureProvider.autoDispose<List<DirectoryUser>>((ref) async {
  final repository = ref.watch(accountsRepositoryProvider);
  return repository.fetchDirectory(limit: 50, offset: 0);
});

final directorySearchProvider = FutureProvider.autoDispose<List<DirectoryUser>>((ref) async {
  final query = ref.watch(directorySearchQueryProvider).trim();

  if (query.isEmpty) {
    return [];
  }

  bool didDispose = false;
  ref.onDispose(() => didDispose = true);

  await Future.delayed(const Duration(milliseconds: 500));

  if (didDispose) throw Exception('Search cancelled due to new input');

  final allUsers = await ref.watch(_directoryListCacheProvider.future);

  return allUsers.where((u) => u.phoneNumber.contains(query)).toList();
});
