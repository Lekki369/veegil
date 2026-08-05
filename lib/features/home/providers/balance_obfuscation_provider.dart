import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

final balanceObfuscationProvider = NotifierProvider<BalanceObfuscationNotifier, bool>(
  BalanceObfuscationNotifier.new,
);

class BalanceObfuscationNotifier extends Notifier<bool> {
  static const _key = 'balance_obfuscation';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  void toggle() {
    final newValue = !state;
    state = newValue;
    ref.read(sharedPreferencesProvider).setBool(_key, newValue);
  }
}
