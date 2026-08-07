import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/security/session_end_reason.dart';

void main() {
  group('SessionEndReason', () {
    test('covers idle timeout, absolute timeout and token rejection', () {
      expect(SessionEndReason.values, [
        SessionEndReason.idleTimeout,
        SessionEndReason.absoluteTimeout,
        SessionEndReason.tokenRejected,
      ]);
    });

    test('gives every reason a non-empty title', () {
      for (final reason in SessionEndReason.values) {
        expect(reason.title, isNotEmpty, reason: '${reason.name} title');
      }
    });

    test('gives every reason a non-empty description', () {
      for (final reason in SessionEndReason.values) {
        expect(reason.description, isNotEmpty, reason: '${reason.name} description');
      }
    });

    test('gives every reason a title distinct from the others', () {
      final titles = SessionEndReason.values.map((r) => r.title).toSet();

      expect(titles, hasLength(SessionEndReason.values.length));
    });

    test('gives every reason a description distinct from the others', () {
      final descriptions =
          SessionEndReason.values.map((r) => r.description).toSet();

      expect(descriptions, hasLength(SessionEndReason.values.length));
    });

    test('never repeats a title as its own description', () {
      for (final reason in SessionEndReason.values) {
        expect(reason.description, isNot(reason.title));
      }
    });
  });

  group('SessionEndReason wording', () {
    test('blames inactivity for an idle timeout', () {
      expect(
        SessionEndReason.idleTimeout.description.toLowerCase(),
        contains('inactiv'),
      );
    });

    test('does not blame inactivity for an absolute timeout', () {
      expect(
        SessionEndReason.absoluteTimeout.description.toLowerCase(),
        isNot(contains('inactiv')),
      );
    });

    test('explains that an absolute timeout happens even while active', () {
      expect(
        SessionEndReason.absoluteTimeout.description.toLowerCase(),
        contains('active'),
      );
    });

    test('describes a rejected token as a sign-in that is no longer valid', () {
      expect(
        SessionEndReason.tokenRejected.description.toLowerCase(),
        contains('no longer valid'),
      );
    });
  });
}
