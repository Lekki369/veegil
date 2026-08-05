import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/session_keep_alive_ref.dart';
import '../../../core/models/money.dart';
import '../repositories/auth_repository.dart';
import '../models/user_model.dart';

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) => SecureTokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(secureTokenStorageProvider);
  return ApiClient(
    tokenStorage: tokenStorage,
    onSessionExpired: () => ref.read(authNotifierProvider.notifier).handleSessionExpired(),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(apiClientProvider).dio,
    tokenStorage: ref.watch(secureTokenStorageProvider),
  );
});

final authNotifierProvider = AsyncNotifierProvider.autoDispose<AuthNotifier, UserModel?>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<UserModel?> {
  late final AuthRepository _repository;

  @override
  Future<UserModel?> build() async {
    _repository = ref.watch(authRepositoryProvider);
    ref.keepAliveForSession();
    
    final token = await ref.read(secureTokenStorageProvider).getToken();
    if (token == null || token.isEmpty) return null;

    try {
      return await _repository.fetchCurrentUser();
    } catch (_) {
      await ref.read(secureTokenStorageProvider).clearToken();
      return null;
    }
  }

  Future<void> login(String phone, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.authenticate('/auth/login', phone, password));
  }

  Future<void> signup(String phone, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.authenticate('/auth/signup', phone, password));
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AsyncData(null);
    await _releaseSessionPins();
  }

  void updateBalanceLocally(double amountDelta) {
    if (state.value != null) {
      final currentUser = state.value!;
      final newBalance = currentUser.balance.asDouble + amountDelta;
      state = AsyncData(
        currentUser.copyWith(
          balance: Money.fromDouble(newBalance),
        ),
      );
    }
  }

  Future<void> handleSessionExpired() async {
    await _repository.logout();
    state = const AsyncData(null);
    await _releaseSessionPins();
  }

  Future<void> _releaseSessionPins() async {
    final registry = ref.read(sessionKeepAliveProvider);
    registry.releaseAll();
  }
}
