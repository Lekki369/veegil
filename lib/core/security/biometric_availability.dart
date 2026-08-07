
enum BiometricAvailability {
  available,
  noHardware,
  noneEnrolled,
  lockedOut,
  unavailable;

  bool get isAvailable => this == BiometricAvailability.available;

  String get explanation {
    switch (this) {
      case BiometricAvailability.available:
        return 'Approve payments with Face ID or your fingerprint.';
      case BiometricAvailability.noHardware:
        return 'This device has no biometric hardware.';
      case BiometricAvailability.noneEnrolled:
        return 'Add a face or fingerprint in your device settings first.';
      case BiometricAvailability.lockedOut:
        return 'Too many attempts. Unlock your device, then try again.';
      case BiometricAvailability.unavailable:
        return 'Biometrics are unavailable on this device right now.';
    }
  }
}
