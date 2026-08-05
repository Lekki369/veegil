import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:freerasp/freerasp.dart';

/// Service that handles device integrity checks using freeRASP.
///
/// Detects rooted/jailbroken devices, hooking frameworks (Frida/Xposed),
/// emulators, app tampering, unofficial stores, and more.
/// Shows a non-dismissible security dialog and force-closes the app
/// when a threat is detected.
class DeviceIntegrityService {
  DeviceIntegrityService._();

  static final DeviceIntegrityService instance = DeviceIntegrityService._();

  /// The navigator key used to show dialogs from anywhere in the app.
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Whether a security dialog is currently being shown (prevents duplicates).
  bool _isDialogShowing = false;

  /// Initialise freeRASP with the given navigator key.
  ///
  /// Call this in `main()` before `runApp()`.
  Future<void> initialise({
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    _navigatorKey = navigatorKey;

    // ── 1. Configure Talsec ──────────────────────────────────────────────
    final config = TalsecConfig(
      androidConfig: AndroidConfig(
        packageName: 'com.veegil.veegil',
        // TODO: Replace with your actual Base64-encoded SHA-256 signing cert hash.
        // Run: keytool -list -v -keystore your.keystore -alias alias | grep SHA-256
        // Then Base64-encode the hex bytes.
        signingCertHashes: ['AKoRuyLMM91E7lQ/RJ/Wl3DVhS3LhKRtesUyp78xLaY='],
        supportedStores: ['com.android.vending'],
      ),
      iosConfig: IOSConfig(
        bundleIds: ['com.veegil.veegil'],
        // TODO: Replace with your actual Apple Developer Team ID.
        teamId: 'YOUR_TEAM_ID',
      ),
      // TODO: Replace with your actual email for weekly security reports.
      watcherMail: 'security@veegil.com',
      isProd: true,
    );

    // ── 2. Define threat callbacks ───────────────────────────────────────
    final callback = ThreatCallback(
      onPrivilegedAccess: () => _handleThreat(
        title: 'Rooted / Jailbroken Device',
        message:
            'This device has been rooted or jailbroken. For your security, '
            'Veegil cannot run on compromised devices.',
      ),
      onHooks: () => _handleThreat(
        title: 'Security Threat Detected',
        message:
            'A hooking framework (e.g. Frida, Xposed) has been detected on '
            'this device. Veegil cannot run in this environment.',
      ),
      onAppIntegrity: () => _handleThreat(
        title: 'App Integrity Compromised',
        message:
            'This copy of Veegil has been tampered with. Please download the '
            'official version from a trusted app store.',
      ),
      onSimulator: () => _handleThreat(
        title: 'Emulator Detected',
        message:
            'Veegil cannot run on emulators or simulators for security reasons.',
      ),
      onDebug: () => _handleThreat(
        title: 'Debugger Detected',
        message:
            'A debugger is attached to this application. Veegil cannot run '
            'in debug mode for security reasons.',
      ),
      onUnofficialStore: () => _handleThreat(
        title: 'Untrusted Installation Source',
        message:
            'Veegil was installed from an untrusted source. Please download '
            'the official version from a trusted app store.',
      ),
      onDeviceBinding: () => _handleThreat(
        title: 'Device Binding Violation',
        message:
            'A device binding issue has been detected. This may indicate '
            'the app has been moved to a different device improperly.',
      ),
      onObfuscationIssues: () => _handleThreat(
        title: 'Security Configuration Issue',
        message:
            'The application code is not properly obfuscated. Please contact '
            'support if this issue persists.',
      ),
      onDeviceID: () => _handleThreat(
        title: 'Device Identification Issue',
        message:
            'A device identification anomaly has been detected. This may '
            'indicate device tampering.',
      ),
      onPasscode: () => _handleThreat(
        title: 'No Device Passcode',
        message:
            'Your device does not have a screen lock set. For security, '
            'please set a passcode, PIN, or biometric lock on your device.',
      ),
    );

    // ── 3. Start freeRASP ────────────────────────────────────────────────
    Talsec.instance.attachListener(callback);
    await Talsec.instance.start(config);
  }

  // ── Private helpers ──────────────────────────────────────────────────────

  void _handleThreat({
    required String title,
    required String message,
  }) {
    debugPrint('[DeviceIntegrity] THREAT: $title');
    _showSecurityDialog(title: title, message: message);
  }

  void _showSecurityDialog({
    required String title,
    required String message,
  }) {
    // Prevent stacking multiple dialogs.
    if (_isDialogShowing) return;

    final context = _navigatorKey?.currentContext;
    if (context == null) {
      // If no context yet (app hasn't fully mounted), force-exit immediately.
      _forceCloseApp();
      return;
    }

    _isDialogShowing = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Icon(
            Icons.shield_outlined,
            color: Colors.red,
            size: 48,
          ),
          title: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _forceCloseApp,
              child: const Text('Close App'),
            ),
          ],
        ),
      ),
    ).then((_) {
      _isDialogShowing = false;
    });
  }

  void _forceCloseApp() {
    if (Platform.isAndroid) {
      SystemNavigator.pop();
    } else {
      // iOS doesn't officially allow programmatic exit, but exit(0) works.
      exit(0);
    }
  }
}
