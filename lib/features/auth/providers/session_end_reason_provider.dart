import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/session_end_reason.dart';

final sessionEndReasonProvider =
    NotifierProvider<SessionEndReasonNotifier, SessionEndReason?>(
  SessionEndReasonNotifier.new,
);

class SessionEndReasonNotifier extends Notifier<SessionEndReason?> {
  @override
  SessionEndReason? build() => null;

  void record(SessionEndReason reason) => state = reason;

  void clear() => state = null;
}
