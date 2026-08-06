import 'package:flutter_riverpod/misc.dart';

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
