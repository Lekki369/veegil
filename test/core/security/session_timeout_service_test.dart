import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/security/session_end_reason.dart';
import 'package:veegil/core/security/session_timeout_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final epoch = DateTime.utc(2026, 1, 1);

  SessionTimeoutService serviceFor(FakeAsync async) {
    return SessionTimeoutService.withClock(() => epoch.add(async.elapsed));
  }

  group('SessionTimeoutService idle timeout', () {
    test('ends the session with idleTimeout after five idle minutes', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        serviceFor(async).start(onSessionExpired: reasons.add);

        async.elapse(SessionTimeoutService.timeoutDuration);

        expect(reasons, [SessionEndReason.idleTimeout]);
      });
    });

    test('keeps the session alive until the fifth idle minute is reached', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        async.elapse(const Duration(minutes: 4, seconds: 59));

        expect(reasons, isEmpty);
        expect(service.isRunning, isTrue);

        service.stop();
      });
    });

    test('postpones the idle expiry when activity resets the timer', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        async.elapse(const Duration(minutes: 4));
        service.resetTimer();
        async.elapse(const Duration(minutes: 1));

        expect(reasons, isEmpty);

        async.elapse(const Duration(minutes: 4));

        expect(reasons, [SessionEndReason.idleTimeout]);
      });
    });

    test('debounces resets so a second one within the same second is ignored',
        () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        async.elapse(const Duration(minutes: 4));
        service.resetTimer();
        async.elapse(const Duration(milliseconds: 500));
        service.resetTimer();
        async.elapse(const Duration(minutes: 4, seconds: 59, milliseconds: 500));

        expect(reasons, [SessionEndReason.idleTimeout]);
      });
    });
  });

  group('SessionTimeoutService absolute timeout', () {
    test('ends the session at ten minutes even while the user stays active',
        () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        for (var minute = 1; minute <= 9; minute++) {
          async.elapse(const Duration(minutes: 1));
          service.resetTimer();
        }

        expect(reasons, isEmpty);

        async.elapse(const Duration(minutes: 1));

        expect(reasons, [SessionEndReason.absoluteTimeout]);
      });
    });

    test('cannot be pushed back past the absolute cap by later resets', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        for (var second = 1; second <= 900; second++) {
          async.elapse(const Duration(seconds: 1));
          service.resetTimer();
        }

        expect(reasons, [SessionEndReason.absoluteTimeout]);
        expect(
          async.elapsed,
          greaterThan(SessionTimeoutService.absoluteTimeoutDuration),
        );
      });
    });
  });

  group('SessionTimeoutService lifecycle', () {
    test('fires the callback exactly once and stops itself afterwards', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        async.elapse(const Duration(minutes: 30));

        expect(reasons, hasLength(1));
        expect(service.isRunning, isFalse);
      });
    });

    test('reports isRunning while a session is active', () {
      fakeAsync((async) {
        final service = serviceFor(async);

        expect(service.isRunning, isFalse);

        service.start(onSessionExpired: (_) {});

        expect(service.isRunning, isTrue);

        service.stop();

        expect(service.isRunning, isFalse);
      });
    });

    test('never calls back when the session is stopped before it expires', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        async.elapse(const Duration(minutes: 4));
        service.stop();
        async.elapse(const Duration(minutes: 30));

        expect(reasons, isEmpty);
        expect(service.isRunning, isFalse);
      });
    });

    test('ignores resetTimer before the session has been started', () {
      fakeAsync((async) {
        final service = serviceFor(async);

        service.resetTimer();

        expect(service.isRunning, isFalse);
        expect(async.nonPeriodicTimerCount, 0);
      });
    });

    test('ignores resetTimer after the session has been stopped', () {
      fakeAsync((async) {
        final reasons = <SessionEndReason>[];
        final service = serviceFor(async)
          ..start(onSessionExpired: reasons.add);

        service.stop();
        service.resetTimer();
        async.elapse(const Duration(minutes: 30));

        expect(reasons, isEmpty);
        expect(service.isRunning, isFalse);
      });
    });
  });
}
