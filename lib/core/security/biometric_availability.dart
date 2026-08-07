// BiometricAvailability is a type the app owns rather than leaking local_auth's
// CanAuthenticateResponse enum into every widget that reads it.
enum BiometricAvailability {
  available,
  noHardware,
  noneEnrolled,
  lockedOut,
  unavailable;

  bool get isAvailable => this == BiometricAvailability.available;
}
