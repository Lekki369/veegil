import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/providers/balance_obfuscation_provider.dart';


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
