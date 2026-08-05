// Basic smoke test for the Veegil app.
//
// This test verifies that the app can be launched without crashing.
// More comprehensive widget tests should be added as the app matures.

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:veegil/main.dart';

void main() {
  testWidgets('App launches without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: VeegilApp()),
    );

    // The login screen should be shown by default
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
