enum BiometricResult {
  success,
  cancelled,
  failed,
  lockedOut,
  unavailable;

  bool get isSuccess => this == BiometricResult.success;

  bool get isSilent => this == BiometricResult.cancelled;

  bool get isRejection =>
      this == BiometricResult.failed || this == BiometricResult.lockedOut;
}
