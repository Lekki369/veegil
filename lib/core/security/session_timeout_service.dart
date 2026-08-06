import 'dart:async';
import 'package:flutter/widgets.dart';

class SessionTimeoutService with WidgetsBindingObserver {
  SessionTimeoutService._();

  static final SessionTimeoutService instance = SessionTimeoutService._();

  static const Duration timeoutDuration = Duration(minutes: 5);

  static const Duration absoluteTimeoutDuration = Duration(minutes: 10);

  static const Duration _debounceInterval = Duration(seconds: 1);

  Timer? _idleTimer;
  Timer? _absoluteTimer;
  DateTime? _backgroundedAt;
  DateTime? _sessionStartedAt;
  DateTime _lastResetTime = DateTime.now();
  VoidCallback? _onSessionExpired;
  bool _isRunning = false;

  bool get isRunning => _isRunning;

  void start({required VoidCallback onSessionExpired}) {
    if (_isRunning) return;

    _onSessionExpired = onSessionExpired;
    _isRunning = true;
    _backgroundedAt = null;
    _sessionStartedAt = DateTime.now();

    WidgetsBinding.instance.addObserver(this);
    _startTimer(timeoutDuration);
    _absoluteTimer = Timer(absoluteTimeoutDuration, _expire);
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

  void resetTimer() {
    if (!_isRunning) return;

    final now = DateTime.now();
    if (now.difference(_lastResetTime) < _debounceInterval) return;

    _lastResetTime = now;
    _idleTimer?.cancel();
    _startTimer(timeoutDuration);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isRunning) return;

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
    _backgroundedAt ??= DateTime.now();
    _idleTimer?.cancel();
    _idleTimer = null;
    _absoluteTimer?.cancel();
    _absoluteTimer = null;
  }

  void _onAppResumed() {
    if (_backgroundedAt == null) return;

    final now = DateTime.now();

    if (_sessionStartedAt != null) {
      final absoluteElapsed = now.difference(_sessionStartedAt!);
      if (absoluteElapsed >= absoluteTimeoutDuration) {
        _expire();
        return;
      }
      _absoluteTimer = Timer(absoluteTimeoutDuration - absoluteElapsed, _expire);
    }

    final elapsed = now.difference(_backgroundedAt!);
    _backgroundedAt = null;

    if (elapsed >= timeoutDuration) {
      _expire();
    } else {
      final remaining = timeoutDuration - elapsed;
      _startTimer(remaining);
    }
  }

  void _startTimer(Duration duration) {
    _idleTimer?.cancel();
    _idleTimer = Timer(duration, _expire);
  }

  void _expire() {
    if (!_isRunning) return;

    final callback = _onSessionExpired;
    stop();
    callback?.call();
  }
}
