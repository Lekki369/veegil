import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/session_keep_alive_ref.dart';
import '../../../core/security/biometric_result.dart';
import '../../../core/security/session_end_reason.dart';
import '../models/biometric_unlock.dart';
import 'biometric_providers.dart';
import 'remembered_phone_provider.dart';
import '../../../core/models/money.dart';
import '../repositories/auth_repository.dart';
import '../models/user_model.dart';
import 'session_end_reason_provider.dart';

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) => SecureTokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(secureTokenStorageProvider);
  return ApiClient(
    tokenStorage: tokenStorage,
    onSessionExpired: () => ref
        .read(authNotifierProvider.notifier)
        .handleSessionExpired(SessionEndReason.tokenRejected),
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
  late AuthRepository _repository;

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
    await _dropEnrolmentFromAnotherAccount();
  }

  Future<void> signup(String phone, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.authenticate('/auth/signup', phone, password));
    await _dropEnrolmentFromAnotherAccount();
  }

  Future<void> _dropEnrolmentFromAnotherAccount() async {
    final phoneNumber = state.value?.phoneNumber;
    if (phoneNumber == null) return;

    await ref.read(biometricLockoutProvider).recordSuccess();
    await ref.read(biometricEnrolmentProvider).forgetUnlessAccountIs(phoneNumber);

    final remembered = ref.read(rememberedPhoneProvider);
    if (remembered != null && remembered != phoneNumber) {
      await ref.read(rememberedPhoneProvider.notifier).remember(phoneNumber);
    }
  }

  Future<bool> verifyPassword(String password) async {
    final phone = state.value?.phoneNumber;
    if (phone == null) return false;

    return _repository.verifyPassword(phone, password);
  }

  Future<void> logout() async {
    await ref.read(biometricEnrolmentProvider).forget();
    await _repository.logout();
    state = const AsyncData(null);
    await _releaseSessionPins();
  }

  Future<BiometricUnlock> loginWithBiometrics() async {
    final phone = ref.read(biometricAccountProvider);
    if (phone == null) return const BiometricUnlock(handled: false);

    final unlocked = await ref
        .read(sessionTimeoutServiceProvider)
        .suppressWhile(() => ref.read(biometricCredentialStoreProvider).read());

    final password = unlocked.password;
    if (password == null) return _rejected(unlocked.result);

    await login(phone, password);
    return const BiometricUnlock(handled: true);
  }

  Future<BiometricUnlock> _rejected(BiometricResult result) async {
    if (!result.isRejection) {
      return BiometricUnlock(handled: result.isSilent);
    }

    final disabled = await ref.read(biometricLockoutProvider).recordFailure();
    return BiometricUnlock(handled: false, biometricsDisabled: disabled);
  }

  void syncBalance(Money balance) {
    final user = state.value;
    if (user == null) return;
    if (user.balance == balance) return;

    state = AsyncData(user.copyWith(balance: balance));
  }

  Future<void> handleSessionExpired(SessionEndReason reason) async {
    ref.read(sessionEndReasonProvider.notifier).record(reason);
    await _repository.logout();
    state = const AsyncData(null);
    await _releaseSessionPins();
  }

  Future<void> _releaseSessionPins() async {
    final registry = ref.read(sessionKeepAliveProvider);
    registry.releaseAll();
  }
}
