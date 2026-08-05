import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

final sessionKeepAliveProvider = Provider<SessionKeepAliveRegistry>((ref) {
  return SessionKeepAliveRegistry();
});

class SessionKeepAliveRegistry {
  final Set<KeepAliveLink> _links = {};

  void register(KeepAliveLink link) {
    _links.add(link);
  }

  void unregister(KeepAliveLink link) {
    _links.remove(link);
  }

  void releaseAll() {
    for (final link in _links) {
      link.close();
    }
    _links.clear();
  }
}

extension SessionKeepAliveRef on Ref {
  void keepAliveForSession() {
    final link = keepAlive();
    final registry = read(sessionKeepAliveProvider);
    registry.register(link);
    onDispose(() => registry.unregister(link));
  }
}
