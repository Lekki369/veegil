import 'package:veegil/core/security/biometric_availability.dart';
import 'package:veegil/core/security/biometric_result.dart';
import 'package:veegil/core/security/biometric_service.dart';

class FakeBiometricService implements BiometricService {
  FakeBiometricService({
    this.availabilityResult = BiometricAvailability.available,
    this.authenticateResult = BiometricResult.success,
  });

  BiometricAvailability availabilityResult;
  BiometricResult authenticateResult;

  final List<String> reasons = [];

  int get promptCount => reasons.length;

  @override
  Future<BiometricAvailability> availability() async => availabilityResult;

  @override
  Future<BiometricResult> authenticate({required String reason}) async {
    reasons.add(reason);
    return authenticateResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
