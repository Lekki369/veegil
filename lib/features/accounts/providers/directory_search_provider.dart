import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/directory_user_model.dart';
import 'accounts_repository_provider.dart'; 

// 1. The input state updated immediately by the UI on every keystroke
final directorySearchQueryProvider = NotifierProvider.autoDispose<DirectorySearchQueryNotifier, String>(DirectorySearchQueryNotifier.new);

class DirectorySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String query) {
    state = query;
  }
}

// 2. Cached directory list — fetched once, shared across searches.
//    Invalidate this provider to force a re-fetch.
final _directoryListCacheProvider = FutureProvider.autoDispose<List<DirectoryUser>>((ref) async {
  final repository = ref.watch(accountsRepositoryProvider);
  return repository.fetchDirectory(limit: 50, offset: 0);
});

// 3. The debounced search that filters the cached list
final directorySearchProvider = FutureProvider.autoDispose<List<DirectoryUser>>((ref) async {
  final query = ref.watch(directorySearchQueryProvider);
  
  // If the input is empty, return an empty list immediately without delaying
  if (query.isEmpty) return [];

  // Flag to track if the provider was disposed while waiting
  bool didDispose = false;
  ref.onDispose(() => didDispose = true);

  // Debounce delay
  await Future.delayed(const Duration(milliseconds: 500));
  
  // If the user typed a new character during the delay, abort this execution
  if (didDispose) throw Exception('Search cancelled due to new input');

  // Filter against the cached directory list
  final allUsers = await ref.watch(_directoryListCacheProvider.future);
  
  return allUsers.where((u) => u.phoneNumber.contains(query)).toList();
});

