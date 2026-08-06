# Veegil Banking Client

**Developer:** Awomewe Olamilekan Oluwatobiloba

## Description

A secure mobile banking client built with Flutter, using a feature-first MVVM
architecture, Riverpod 3.x state management, and defence-in-depth financial
security controls.

**Key Engineering Highlights:**

* **Transport security:** JWTs held in `flutter_secure_storage` (Keychain
  `first_unlock` on iOS), and SHA-256 certificate pinning against the API's leaf
  certificate to prevent MITM interception. The pin is supplied at build time,
  never committed.
* **Runtime security:** freeRASP device integrity checks (root/jailbreak,
  hooking frameworks, tampering, unofficial install sources), screen-capture and
  task-switcher obfuscation via `secure_application`, and a five-minute idle
  session timeout that accounts for time spent backgrounded.
* **Resilience:** An `IdempotencyInterceptor` plus pre-flight local caching, so a
  network timeout on a deposit or transfer can never produce a double charge —
  the intent is recorded under a stable idempotency key before the request is
  sent, and a timeout deliberately leaves it replayable rather than failed.
* **Performance:** Debounced directory search (`GET /accounts/list`) that filters
  a cached list client-side to respect API limits, and session-scoped provider
  teardown that releases all per-user state atomically on logout to prevent
  cross-account data leaks.
* **UX:** Hook-driven bottom sheets, optimistic balance updates with rollback on
  failure, skeleton loaders, and a balance obfuscation toggle.

## How to Run the App

### Prerequisites

* Flutter SDK (stable channel), Dart SDK `^3.12.2`
* An Android emulator, iOS simulator, or physical device

### Development builds

```bash
flutter pub get
flutter run
```

Debug builds intentionally skip two release-only controls:

* **freeRASP is not armed.** Its debugger and simulator callbacks force-close the
  app, which would kill `flutter run` before the first frame.
* **Certificate pinning is skipped** unless `CERT_PIN_SHA256` is defined, falling
  back to the platform's trusted roots.

To exercise pinning locally, pass the pin explicitly:

```bash
flutter run --dart-define=CERT_PIN_SHA256=<sha256-of-leaf-cert>
```

### Release builds

Release builds require all four security values. They are read via
`String.fromEnvironment` and the app fails fast at startup if any are missing.

```bash
flutter build apk --release \
  --dart-define=CERT_PIN_SHA256=<sha256-of-leaf-cert> \
  --dart-define=RASP_ANDROID_CERT_HASH=<base64-sha256-of-signing-cert> \
  --dart-define=RASP_IOS_TEAM_ID=<apple-team-id> \
  --dart-define=RASP_WATCHER_MAIL=<security-report-address>
```

Obtaining the values:

```bash
# Server leaf certificate fingerprint
openssl s_client -connect bankapi.veegil.com:443 \
  | openssl x509 -noout -fingerprint -sha256

# Android signing certificate hash (base64-encode the raw SHA-256 bytes)
keytool -list -v -keystore your.keystore -alias your-alias | grep SHA-256
```

The iOS team ID comes from the membership page of your Apple Developer account.

### Tests

```bash
flutter analyze
flutter test
flutter test test/widget_test.dart          # single file
flutter test --plain-name "App launches"    # single test
```

## Current Scope

Implemented: authentication (login/signup, token persistence, session expiry),
balance display with obfuscation toggle, deposits, transfers with directory
search, and an income/expense breakdown chart.

Not yet implemented:

* **Withdrawals** — `TransactionAction.withdraw` exists in the model layer, but
  there is no repository method or UI for it.
* **Transaction list and infinite scroll** — `PaginationNotifier` and
  `TransactionsPaginationNotifier` are written and fetch the first page (used by
  the dashboard chart), but no screen renders the list and nothing calls
  `fetchNextPage()`.
* **Pending-intent replay** — transaction intents left `pending` by a network
  timeout are persisted to Hive but are not yet re-sent or surfaced to the user
  on next launch.
