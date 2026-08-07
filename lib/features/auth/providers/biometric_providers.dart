import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/biometric_credential_store.dart';
import '../../../core/security/biometric_service.dart';
import '../../home/providers/balance_obfuscation_provider.dart';

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => BiometricService(),
);

final biometricCredentialStoreProvider = Provider<BiometricCredentialStore>(
  (ref) => BiometricCredentialStore(),
);

// Whether the user has opted into biometric unlock on this device.
//
// Device-scoped, not account-scoped: SharedPreferences has no notion of a user.
// AuthNotifier.logout() turns it off so the next account cannot inherit the
// previous one's opt-in. See [rememberedPhoneProvider] for the matching guard
// that stops a stored credential being replayed for a different phone number.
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
