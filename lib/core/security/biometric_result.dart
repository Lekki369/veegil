// The outcome of a biometric prompt, reduced to the cases the app reacts to
// differently. `cancelled` is deliberately distinct from `failed`: a user who
// dismisses the sheet has not hit an error and must not be shown one.
enum BiometricResult {
  success,
  cancelled,
  failed,
  lockedOut,
  unavailable;

  bool get isSuccess => this == BiometricResult.success;

  // A cancel is the user changing their mind, so the caller stays silent.
  bool get isSilent => this == BiometricResult.cancelled;
}
