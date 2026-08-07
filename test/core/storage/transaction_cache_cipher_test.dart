import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/storage/transaction_cache_cipher.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('TransactionCacheCipher', () {
    test('generates a cipher when no key is stored', () async {
      final cipher = await TransactionCacheCipher().resolve();

      expect(cipher, isNotNull);
    });

    test('persists the generated key to secure storage', () async {
      await TransactionCacheCipher().resolve();

      const storage = FlutterSecureStorage();
      final stored = await storage.read(key: 'veegil_transaction_cache_key');

      expect(stored, isNotNull);
    });

    test('reuses the stored key across instances', () async {
      await TransactionCacheCipher().resolve();

      const storage = FlutterSecureStorage();
      final first = await storage.read(key: 'veegil_transaction_cache_key');

      await TransactionCacheCipher().resolve();
      final second = await storage.read(key: 'veegil_transaction_cache_key');

      expect(second, first);
    });

    test('replaces a stored key of the wrong length', () async {
      const storage = FlutterSecureStorage();
      await storage.write(
        key: 'veegil_transaction_cache_key',
        value: 'dG9vLXNob3J0',
      );

      await TransactionCacheCipher().resolve();

      final replaced = await storage.read(key: 'veegil_transaction_cache_key');
      expect(replaced, isNot('dG9vLXNob3J0'));
    });

    test('generates a different key for a different install', () async {
      await TransactionCacheCipher().resolve();
      const storage = FlutterSecureStorage();
      final first = await storage.read(key: 'veegil_transaction_cache_key');

      FlutterSecureStorage.setMockInitialValues({});
      await TransactionCacheCipher().resolve();
      final second = await storage.read(key: 'veegil_transaction_cache_key');

      expect(second, isNot(first));
    });
  });
}
