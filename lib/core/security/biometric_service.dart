import 'package:local_auth/local_auth.dart';
import 'biometric_availability.dart';
import 'biometric_result.dart';

class BiometricService {
  BiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<BiometricAvailability> availability() async {
    try {
      if (!await _auth.canCheckBiometrics) {
        return BiometricAvailability.noHardware;
      }
      if ((await _auth.getAvailableBiometrics()).isEmpty) {
        return BiometricAvailability.noneEnrolled;
      }
      return BiometricAvailability.available;
    } on LocalAuthException catch (e) {
      return _availabilityFor(e.code);
    } catch (_) {
      return BiometricAvailability.unavailable;
    }
  }

  Future<BiometricResult> authenticate({required String reason}) async {
    try {
      final succeeded = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return succeeded ? BiometricResult.success : BiometricResult.failed;
    } on LocalAuthException catch (e) {
      return _resultFor(e.code);
    }
  }

  BiometricAvailability _availabilityFor(LocalAuthExceptionCode code) {
    switch (code) {
      case LocalAuthExceptionCode.noBiometricHardware:
        return BiometricAvailability.noHardware;
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noCredentialsSet:
        return BiometricAvailability.noneEnrolled;
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        return BiometricAvailability.lockedOut;
      default:
        return BiometricAvailability.unavailable;
    }
  }

  BiometricResult _resultFor(LocalAuthExceptionCode code) {
    switch (code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
      case LocalAuthExceptionCode.timeout:
        return BiometricResult.cancelled;
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        return BiometricResult.lockedOut;
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noBiometricHardware:
      case LocalAuthExceptionCode.noCredentialsSet:
        return BiometricResult.unavailable;
      default:
        return BiometricResult.failed;
    }
  }
}
