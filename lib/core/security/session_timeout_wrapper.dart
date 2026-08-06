import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../main.dart' show navigatorKey;
import 'session_expired_dialog.dart';
import 'session_timeout_service.dart';

class SessionTimeoutWrapper extends HookConsumerWidget {
  const SessionTimeoutWrapper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      SessionTimeoutService.instance.start(
        onSessionExpired: () {
          ref.read(authNotifierProvider.notifier).handleSessionExpired();
          SessionExpiredDialog.show(navigatorKey: navigatorKey);
        },
      );
      return SessionTimeoutService.instance.stop;
    }, const []);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => SessionTimeoutService.instance.resetTimer(),
      onPointerMove: (_) => SessionTimeoutService.instance.resetTimer(),
      onPointerUp: (_) => SessionTimeoutService.instance.resetTimer(),
      child: child,
    );
  }
}
