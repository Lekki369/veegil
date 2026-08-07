import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/biometric_availability.dart';
import '../../../core/security/biometric_credential_store.dart';
import '../../../core/security/biometric_result.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/security/session_timeout_service.dart';
import '../../home/providers/balance_obfuscation_provider.dart';

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => BiometricService(),
);

final biometricCredentialStoreProvider = Provider<BiometricCredentialStore>(
  (ref) => BiometricCredentialStore(),
);

final sessionTimeoutServiceProvider = Provider<SessionTimeoutService>(
  (ref) => SessionTimeoutService.instance,
);

final biometricAvailabilityProvider = FutureProvider<BiometricAvailability>(
  (ref) => ref.read(biometricServiceProvider).availability(),
);

final biometricAccountProvider =
    NotifierProvider<BiometricAccountNotifier, String?>(
  BiometricAccountNotifier.new,
);

class BiometricAccountNotifier extends Notifier<String?> {
  static const _key = 'biometric_account';

  @override
  String? build() {
    return ref.watch(sharedPreferencesProvider).getString(_key);
  }

  Future<void> remember(String phoneNumber) async {
    state = phoneNumber;
    await ref.read(sharedPreferencesProvider).setString(_key, phoneNumber);
  }

  Future<void> forget() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}

final biometricEnrolmentProvider = Provider<BiometricEnrolment>(
  BiometricEnrolment.new,
);

class BiometricEnrolment {
  BiometricEnrolment(this._ref);

  final Ref _ref;

  Future<BiometricResult> enrol({
    required String phoneNumber,
    required String password,
  }) async {
    final store = _ref.read(biometricCredentialStoreProvider);
    final saved = await _ref
        .read(sessionTimeoutServiceProvider)
        .suppressWhile(() => store.save(password));

    if (!saved.isSuccess) return saved;

    await _ref.read(biometricAccountProvider.notifier).remember(phoneNumber);
    await _ref.read(biometricEnabledProvider.notifier).enable();

    return saved;
  }

  Future<void> forget() async {
    await _ref.read(biometricCredentialStoreProvider).clear();
    await _ref.read(biometricAccountProvider.notifier).forget();
    await _ref.read(biometricEnabledProvider.notifier).disable();
  }

  Future<void> forgetUnlessAccountIs(String phoneNumber) async {
    final owner = _ref.read(biometricAccountProvider);
    if (owner == null || owner == phoneNumber.trim()) return;

    await forget();
  }
}

final biometricEnabledProvider =
    NotifierProvider<BiometricEnabledNotifier, bool>(
  BiometricEnabledNotifier.new,
);

class BiometricEnabledNotifier extends Notifier<bool> {
  static const _key = 'biometric_enabled';

  @override
  bool build() {
    return ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;
  }

  Future<void> enable() => _write(true);

  Future<void> disable() => _write(false);

  Future<void> _write(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}
