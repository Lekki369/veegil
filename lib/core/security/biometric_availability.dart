
enum BiometricAvailability {
  available,
  noHardware,
  noneEnrolled,
  lockedOut,
  unavailable;

  bool get isAvailable => this == BiometricAvailability.available;
}
