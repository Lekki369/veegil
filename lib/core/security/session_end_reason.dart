enum SessionEndReason {
  idleTimeout,
  absoluteTimeout,
  tokenRejected;

  String get title {
    switch (this) {
      case SessionEndReason.idleTimeout:
        return 'Session timed out';
      case SessionEndReason.absoluteTimeout:
        return 'Session ended';
      case SessionEndReason.tokenRejected:
        return 'You were signed out';
    }
  }

  String get description {
    switch (this) {
      case SessionEndReason.idleTimeout:
        return 'You were inactive for a while, so we ended your session to '
            'keep your account safe. Log in to pick up where you left off.';
      case SessionEndReason.absoluteTimeout:
        return 'For your security, sessions end automatically after a set '
            'time, even while you are active. Log in to continue.';
      case SessionEndReason.tokenRejected:
        return 'Your sign-in is no longer valid. This can happen after a '
            'password change or when a session is used elsewhere.';
    }
  }
}
