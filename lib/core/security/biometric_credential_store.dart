import 'package:biometric_storage/biometric_storage.dart';
import 'biometric_availability.dart';
import 'biometric_result.dart';


class BiometricCredentialStore {
  BiometricCredentialStore({BiometricStorage? storage})
      : _storage = storage ?? BiometricStorage();

  static const String _storageKey = 'veegil_account_password';

  final BiometricStorage _storage;

  Future<BiometricAvailability> availability() async {
    try {
      return _availabilityFor(await _storage.canAuthenticate());
    } catch (_) {
      return BiometricAvailability.unavailable;
    }
  }

  Future<BiometricResult> save(String password) async {
    try {
      final file = await _file();
      await file.write(password);
      return BiometricResult.success;
    } on AuthException catch (e) {
      return _resultFor(e.code);
    } catch (_) {
      return BiometricResult.failed;
    }
  }


  Future<({BiometricResult result, String? password})> read() async {
    try {
      final file = await _file();
      final password = await file.read();

      if (password == null || password.isEmpty) {
        return (result: BiometricResult.unavailable, password: null);
      }
      return (result: BiometricResult.success, password: password);
    } on AuthException catch (e) {
      return (result: _resultFor(e.code), password: null);
    } catch (_) {
      return (result: BiometricResult.failed, password: null);
    }
  }

  Future<void> clear() async {
    try {
      await (await _file()).delete();
    } catch (_) {

    }
  }

  Future<BiometricStorageFile> _file() {
    return _storage.getStorage(
      _storageKey,
      options: StorageFileInitOptions(
        authenticationRequired: true,
        androidBiometricOnly: true,
        darwinBiometricOnly: true,
      ),
    );
  }

  BiometricAvailability _availabilityFor(CanAuthenticateResponse response) {
    switch (response) {
      case CanAuthenticateResponse.success:
        return BiometricAvailability.available;
      case CanAuthenticateResponse.errorNoHardware:
      case CanAuthenticateResponse.unsupported:
        return BiometricAvailability.noHardware;
      case CanAuthenticateResponse.errorNoBiometricEnrolled:
      case CanAuthenticateResponse.errorPasscodeNotSet:
        return BiometricAvailability.noneEnrolled;
      case CanAuthenticateResponse.errorHwUnavailable:
      case CanAuthenticateResponse.statusUnknown:
        return BiometricAvailability.unavailable;
    }
  }

  BiometricResult _resultFor(AuthExceptionCode code) {
    switch (code) {
      case AuthExceptionCode.userCanceled:
      case AuthExceptionCode.canceled:
      case AuthExceptionCode.timeout:
        return BiometricResult.cancelled;
      case AuthExceptionCode.linuxAppArmorDenied:
      case AuthExceptionCode.unknown:
        return BiometricResult.failed;
    }
  }
}
