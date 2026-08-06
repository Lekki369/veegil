import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

abstract final class SecurityConfig {
  const SecurityConfig._();

  static const String certPinSha256 = String.fromEnvironment('CERT_PIN_SHA256');

  static const String raspAndroidCertHash =
      String.fromEnvironment('RASP_ANDROID_CERT_HASH');

  static const String raspIosTeamId = String.fromEnvironment('RASP_IOS_TEAM_ID');

  static const String raspWatcherMail =
      String.fromEnvironment('RASP_WATCHER_MAIL');

  static const bool _securityDisabled = bool.fromEnvironment('DISABLE_SECURITY');

  static bool get isTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static String get modeName {
    if (isTest) return 'test';
    if (kDebugMode) return 'debug';
    if (kProfileMode) return 'profile';
    return 'release';
  }

  static bool get enforce => kReleaseMode && !isTest && !_securityDisabled;

  static bool get isPinningEnabled => enforce && certPinSha256.isNotEmpty;

  static bool get isRaspEnabled =>
      enforce &&
      raspAndroidCertHash.isNotEmpty &&
      raspIosTeamId.isNotEmpty &&
      raspWatcherMail.isNotEmpty;

  static List<String> get missingDefines => [
        if (certPinSha256.isEmpty) 'CERT_PIN_SHA256',
        if (raspAndroidCertHash.isEmpty) 'RASP_ANDROID_CERT_HASH',
        if (raspIosTeamId.isEmpty) 'RASP_IOS_TEAM_ID',
        if (raspWatcherMail.isEmpty) 'RASP_WATCHER_MAIL',
      ];

  static void validate() {
    if (!enforce) {
      debugPrint(
        '[SecurityConfig] ${modeName.toUpperCase()} build — certificate '
        'pinning and device integrity checks are DISABLED.',
      );
      return;
    }

    if (missingDefines.isNotEmpty) {
      throw StateError(
        'Release build is missing required security configuration: '
        '${missingDefines.join(', ')}.\n'
        'Rebuild with --dart-define=<NAME>=<value> for each, or '
        '--dart-define=DISABLE_SECURITY=true for a deliberately unhardened '
        'QA build.',
      );
    }
  }
}
