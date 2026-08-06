import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/providers/session_keep_alive_ref.dart';
import 'package:veegil/core/providers/session_keep_alive_registry.dart';

void main() {
  group('keepAliveForSession', () {
    late List<String> disposed;

    Provider<String> pinnedProvider(String name) {
      return Provider.autoDispose<String>((ref) {
        ref.keepAliveForSession();
        ref.onDispose(() => disposed.add(name));
        return name;
      });
    }

    setUp(() => disposed = []);

    test('keeps an autoDispose provider alive after its listener is gone', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final provider = pinnedProvider('cached');

      container.listen(provider, (_, _) {}).close();
      await Future<void>.delayed(Duration.zero);

      expect(disposed, isEmpty);
    });

    test('releaseAll disposes every pinned provider', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final first = pinnedProvider('first');
      final second = pinnedProvider('second');

      container.listen(first, (_, _) {}).close();
      container.listen(second, (_, _) {}).close();

      container.read(sessionKeepAliveProvider).releaseAll();
      await Future<void>.delayed(Duration.zero);

      expect(disposed, containsAll(['first', 'second']));
    });

    test('providers rebuild with fresh state after releaseAll', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      var buildCount = 0;
      final provider = Provider.autoDispose<int>((ref) {
        ref.keepAliveForSession();
        return ++buildCount;
      });

      container.listen(provider, (_, _) {}).close();
      expect(container.read(provider), 1);

      container.read(sessionKeepAliveProvider).releaseAll();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(provider), 2);
    });
  });

  group('SessionKeepAliveRegistry', () {
    test('releaseAll closes each link exactly once', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      var disposeCount = 0;
      final provider = Provider.autoDispose<String>((ref) {
        ref.keepAliveForSession();
        ref.onDispose(() => disposeCount++);
        return 'value';
      });

      container.listen(provider, (_, _) {}).close();

      final registry = container.read(sessionKeepAliveProvider);
      registry.releaseAll();
      registry.releaseAll();
      await Future<void>.delayed(Duration.zero);

      expect(disposeCount, 1);
    });

    test('is exposed as a single instance per container', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(sessionKeepAliveProvider),
        same(container.read(sessionKeepAliveProvider)),
      );
      expect(
        container.read(sessionKeepAliveProvider),
        isA<SessionKeepAliveRegistry>(),
      );
    });
  });
}
