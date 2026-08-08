class BiometricUnlock {
  const BiometricUnlock({
    required this.handled,
    this.biometricsDisabled = false,
  });

  final bool handled;
  final bool biometricsDisabled;
}
