import 'package:flutter/material.dart';

class SessionExpiredDialog {
  static bool _isShowing = false;

  static void show({
    required GlobalKey<NavigatorState> navigatorKey,
    VoidCallback? onConfirm,
  }) {
    if (_isShowing) return;

    final context = navigatorKey.currentContext;
    if (context == null) return;

    _isShowing = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Icon(
            Icons.timer_off_rounded,
            color: Colors.deepOrange,
            size: 48,
          ),
          title: const Text(
            'Session Expired',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Your session has expired due to inactivity. '
            'Please log in again to continue.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: () {
                _isShowing = false;
                Navigator.of(dialogContext).pop();
                onConfirm?.call();
              },
              child: const Text('Log In Again'),
            ),
          ],
        ),
      ),
    ).then((_) {
      _isShowing = false;
    });
  }
}
