import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/providers/balance_obfuscation_provider.dart';

// The phone number the user last logged in with, remembered only when they ask
// for it. Not a secret: it is the account number, and /accounts/list already
// publishes every one of them.
//
// It also serves as the account guard for biometric login. The stored password
// belongs to whichever account enabled the toggle, so a mismatch between this
// value and the phone in the field means the credential is not theirs to use.
final rememberedPhoneProvider =
    NotifierProvider<RememberedPhoneNotifier, String?>(
  RememberedPhoneNotifier.new,
);

class RememberedPhoneNotifier extends Notifier<String?> {
  static const _key = 'remembered_phone';

  @override
  String? build() {
    return ref.watch(sharedPreferencesProvider).getString(_key);
  }

  Future<void> remember(String phone) async {
    state = phone;
    await ref.read(sharedPreferencesProvider).setString(_key, phone);
  }

  Future<void> forget() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_key);
  }

  bool matches(String phone) {
    final remembered = state;
    return remembered != null && remembered == phone.trim();
  }
}
