import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/accounts_repository.dart';
import '../../../features/auth/providers/auth_providers.dart';

final accountsRepositoryProvider = Provider<AccountsRepository>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  return AccountsRepository(dio);
});
