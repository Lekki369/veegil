import 'package:veegil/core/security/biometric_availability.dart';
import 'package:veegil/core/security/biometric_credential_store.dart';
import 'package:veegil/core/security/biometric_result.dart';

class FakeBiometricCredentialStore implements BiometricCredentialStore {
  FakeBiometricCredentialStore({
    this.availabilityResult = BiometricAvailability.available,
    this.saveResult = BiometricResult.success,
    this.readResult = BiometricResult.success,
    String? storedPassword,
  }) : _password = storedPassword;

  BiometricAvailability availabilityResult;
  BiometricResult saveResult;
  BiometricResult readResult;

  String? _password;

  int readCount = 0;
  int clearCount = 0;

  String? get storedPassword => _password;

  @override
  Future<BiometricAvailability> availability() async => availabilityResult;

  @override
  Future<BiometricResult> save(String password) async {
    if (saveResult == BiometricResult.success) _password = password;
    return saveResult;
  }

  @override
  Future<({BiometricResult result, String? password})> read() async {
    readCount++;

    if (readResult != BiometricResult.success) {
      return (result: readResult, password: null);
    }
    if (_password == null) {
      return (result: BiometricResult.unavailable, password: null);
    }
    return (result: BiometricResult.success, password: _password);
  }

  @override
  Future<void> clear() async {
    clearCount++;
    _password = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
