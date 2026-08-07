import 'dart:async';
import 'package:flutter/widgets.dart';

import 'session_end_reason.dart';

typedef SessionClock = DateTime Function();

class SessionTimeoutService with WidgetsBindingObserver {
  SessionTimeoutService._({SessionClock? clock})
      : _now = clock ?? DateTime.now {
    _lastResetTime = _now();
  }

  static final SessionTimeoutService instance = SessionTimeoutService._();

  @visibleForTesting
  factory SessionTimeoutService.withClock(SessionClock clock) {
    return SessionTimeoutService._(clock: clock);
  }

  static const Duration timeoutDuration = Duration(minutes: 5);

  static const Duration absoluteTimeoutDuration = Duration(minutes: 10);

  static const Duration _debounceInterval = Duration(seconds: 1);

  final SessionClock _now;

  Timer? _idleTimer;
  Timer? _absoluteTimer;
  DateTime? _backgroundedAt;
  DateTime? _sessionStartedAt;
  late DateTime _lastResetTime;
  void Function(SessionEndReason reason)? _onSessionExpired;
  bool _isRunning = false;
  int _suppressionDepth = 0;

  bool get isRunning => _isRunning;

  @visibleForTesting
  bool get isSuppressed => _suppressionDepth > 0;

  Future<T> suppressWhile<T>(Future<T> Function() action) async {
    _suppressionDepth++;
    try {
      return await action();
    } finally {
      _suppressionDepth--;
      if (_suppressionDepth == 0) resetTimer(force: true);
    }
  }

  void start({
    required void Function(SessionEndReason reason) onSessionExpired,
  }) {
    if (_isRunning) return;

    _onSessionExpired = onSessionExpired;
    _isRunning = true;
    _backgroundedAt = null;
    _sessionStartedAt = _now();
    _lastResetTime = _now();

    WidgetsBinding.instance.addObserver(this);
    _startTimer(timeoutDuration);
    _absoluteTimer = Timer(
      absoluteTimeoutDuration,
      () => _expire(SessionEndReason.absoluteTimeout),
    );
  }

  void stop() {
    _isRunning = false;
    _idleTimer?.cancel();
    _idleTimer = null;
    _absoluteTimer?.cancel();
    _absoluteTimer = null;
    _backgroundedAt = null;
    _sessionStartedAt = null;
    _onSessionExpired = null;

    WidgetsBinding.instance.removeObserver(this);
  }

  void resetTimer({bool force = false}) {
    if (!_isRunning) return;

    final now = _now();
    if (!force && now.difference(_lastResetTime) < _debounceInterval) return;

    _lastResetTime = now;
    _idleTimer?.cancel();
    _startTimer(timeoutDuration);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isRunning) return;
    if (isSuppressed) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _onAppBackgrounded();
        break;
      case AppLifecycleState.resumed:
        _onAppResumed();
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onAppBackgrounded() {
    _backgroundedAt ??= _now();
    _idleTimer?.cancel();
    _idleTimer = null;
    _absoluteTimer?.cancel();
    _absoluteTimer = null;
  }

  void _onAppResumed() {
    if (_backgroundedAt == null) return;

    final now = _now();

    if (_sessionStartedAt != null) {
      final absoluteElapsed = now.difference(_sessionStartedAt!);
      if (absoluteElapsed >= absoluteTimeoutDuration) {
        _expire(SessionEndReason.absoluteTimeout);
        return;
      }
      _absoluteTimer = Timer(
        absoluteTimeoutDuration - absoluteElapsed,
        () => _expire(SessionEndReason.absoluteTimeout),
      );
    }

    final elapsed = now.difference(_backgroundedAt!);
    _backgroundedAt = null;

    if (elapsed >= timeoutDuration) {
      _expire(SessionEndReason.idleTimeout);
    } else {
      _startTimer(timeoutDuration - elapsed);
    }
  }

  void _startTimer(Duration duration) {
    _idleTimer?.cancel();
    _idleTimer = Timer(duration, () => _expire(SessionEndReason.idleTimeout));
  }

  void _expire(SessionEndReason reason) {
    if (!_isRunning) return;

    final callback = _onSessionExpired;
    stop();
    callback?.call(reason);
  }
}
