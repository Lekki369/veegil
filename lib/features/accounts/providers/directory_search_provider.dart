import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/directory_user_model.dart';
import 'accounts_repository_provider.dart'; 

// 1. The input state updated immediately by the UI on every keystroke
final directorySearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

// 2. The debounced network request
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

  final repository = ref.watch(accountsRepositoryProvider);
  
  // Fetch the directory. (Since the API doesn't take a search query parameter,
  // we fetch the paginated list and filter it locally).
  final users = await repository.fetchDirectory(limit: 50, offset: 0);
  
  return users.where((u) => u.phoneNumber.contains(query)).toList();
});
