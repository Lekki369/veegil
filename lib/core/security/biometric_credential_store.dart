import 'package:biometric_storage/biometric_storage.dart';
import 'biometric_availability.dart';
import 'biometric_result.dart';

// Stores the account password behind a hardware-backed biometric gate.
//
// The gate is enforced by the OS, not by this class: the AES key lives in the
// Android Keystore / iOS Secure Enclave marked auth-required, so the ciphertext
// cannot be decrypted without a live biometric match. A Keychain dump or a
// rooted-device read yields ciphertext only.
//
// darwinBiometricOnly maps to SecAccessControl `.biometryCurrentSet`, which
// invalidates the key when biometrics are re-enrolled — so adding a new face or
// fingerprint does NOT grant access to an already-stored password.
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

  // Writing prompts for a biometric too, so a user who cannot authenticate
  // never ends up with a credential they are unable to read back.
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

  // Returns the password on success. A null password with a success result is
  // not possible: absence is reported as BiometricResult.unavailable, so the
  // caller never has to disambiguate "no credential" from "wrong finger".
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
      // Clearing is best-effort: it runs on logout, which must not fail
      // because the OS declined to show a prompt.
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
