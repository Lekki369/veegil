import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'session_keep_alive_registry.dart';

final sessionKeepAliveProvider = Provider<SessionKeepAliveRegistry>((ref) {
  return SessionKeepAliveRegistry();
});

extension SessionKeepAliveRef on Ref {
  void keepAliveForSession() {
    final link = keepAlive();
    final registry = read(sessionKeepAliveProvider);
    registry.register(link);
    onDispose(() => registry.unregister(link));
  }
}
