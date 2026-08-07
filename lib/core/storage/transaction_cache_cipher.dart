import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

class TransactionCacheCipher {
  TransactionCacheCipher({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  static const String _keyName = 'veegil_transaction_cache_key';

  final FlutterSecureStorage _storage;

  Future<HiveAesCipher> resolve() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null) {
      final decoded = base64Url.decode(existing);
      if (decoded.length == 32) return HiveAesCipher(decoded);
    }

    final generated = _generateKey();
    await _storage.write(key: _keyName, value: base64Url.encode(generated));
    return HiveAesCipher(generated);
  }

  List<int> _generateKey() {
    final random = Random.secure();
    return List<int>.generate(32, (_) => random.nextInt(256));
  }
}
