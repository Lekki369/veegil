# Veegil Banking Client

**Awomewe Olamilekan Oluwatobiloba**

[![Download APK](https://img.shields.io/badge/Download-Android_APK-green?style=for-the-badge&logo=android)](https://drive.google.com/file/d/1L8LePctKrj2-p8vUQ4H5pUHVvtUgzIgX/view?usp=sharing)

## Description

A mobile banking client for the Veegil assessment, written in Flutter against the
live Veegil API. It covers the four user stories in the brief: sign up and log in
with a phone number as the account number, deposit, withdraw, transfer money to
another user found through a searchable directory, a pie chart splitting deposits
against withdrawals, and a paginated transaction list.

The part of the brief I treated as a correctness problem rather than a header is
the stable `Idempotency-Key` on money-moving retries. A transaction intent is
written to a local Hive cache under its key *before* the request goes out, and a
connection or receive timeout deliberately leaves that intent replayable instead
of marking it failed — a timeout means the server may already have moved the
money. Retrying the same action, amount and recipient reuses the same key, so the
server can collapse the duplicate. See [Idempotency](#idempotency-and-retry-safety).

Two controls go beyond the brief, which does not mention security: SHA-256
certificate pinning and freeRASP device-integrity checks, both release-only and
configured at build time. Session-scoped provider teardown releases all per-user
state atomically on logout so cached data cannot leak between accounts.

Stack: Flutter (Dart SDK `^3.12.2`), Riverpod 3.x, go_router, Dio, Hive,
Material 3 with light and dark themes.

### Platform target

**Android is the target platform** — a release APK ships with this submission,
and that is the intended way to run the app without a toolchain. The iOS project
is configured and the app builds and runs on iOS, but the UI is Material 3
throughout; there is no Cupertino adaptation. The only iOS-specific behaviour is
the Keychain accessibility class on the transaction-cache encryption key.

## How to Run the App

### Prerequisites

- Flutter SDK, stable channel (developed on 3.44.8) with Dart SDK `^3.12.2`
- An Android emulator, iOS simulator, or a physical device

### Run

```bash
flutter pub get
flutter run
```

No `--dart-define` flags are needed for a debug build, and there is no codegen
step — models are hand-written `fromJson`/`toJson`, so no `build_runner`.

### Test account

```text
Phone number: 08100177435
Password:     password
```

Sign-up is also live: the login screen toggles to "Create Account" and posts to
`/auth/signup`. Passwords are 8–128 characters and phone numbers are digits only,
matching the API's rules.

### What a debug build deliberately does not do

Both release-only controls are gated on `kReleaseMode`
(`lib/core/config/security_config.dart`), so a reviewer can launch the app on an
emulator without configuring anything:

- **freeRASP is not armed.** Its `onDebug` and `onSimulator` callbacks force-close
  the app, which would kill `flutter run` before the first frame.
- **Certificate pinning is off**, falling back to the platform's trusted roots.

Because the gate is `kReleaseMode`, passing `CERT_PIN_SHA256` to `flutter run`
does *not* switch pinning on — pinning can only be exercised in a release build.
On startup, `SecurityConfig.validate()` prints the active mode and states plainly
that both controls are disabled.

## Release builds

A release build requires all four security values. They are read via
`String.fromEnvironment`, are absent from version control, and the app throws a
`StateError` at startup naming every missing one rather than shipping a
half-configured binary.

```bash
flutter build apk --release \
  --dart-define=CERT_PIN_SHA256=<sha256-of-leaf-cert> \
  --dart-define=RASP_ANDROID_CERT_HASH=<base64-sha256-of-signing-cert> \
  --dart-define=RASP_IOS_TEAM_ID=<apple-team-id> \
  --dart-define=RASP_WATCHER_MAIL=<security-report-address>
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

Obtaining the values:

```bash
# Server leaf certificate fingerprint (strip the colons, lowercase it)
openssl s_client -connect bankapi.veegil.com:443 </dev/null \
  | openssl x509 -noout -fingerprint -sha256

# Android signing certificate hash (base64-encode the raw SHA-256 bytes)
keytool -list -v -keystore your.keystore -alias your-alias | grep SHA-256
```

`RASP_IOS_TEAM_ID` comes from the membership page of your Apple Developer
account. `RASP_WATCHER_MAIL` is the address freeRASP sends threat reports to.

For a release build intended for QA without hardening, `--dart-define=DISABLE_SECURITY=true`
skips the requirement explicitly. It is deliberately loud rather than a silent
fallback.

## Tests

**434 tests, all passing.** `flutter analyze` reports no issues.

```bash
flutter analyze
flutter test
flutter test test/widget_test.dart          # single file
flutter test --plain-name "App launches"    # single test
```

Tests mirror the `lib/` tree under `test/`. There is no mocking package — fakes
sit at the seams the code already exposes: a fake `HttpClientAdapter` for Dio,
in-memory implementations of `SecureTokenStorage` and `LocalTransactionCache`,
and provider overrides for notifiers (`test/support/`).

The suite pins the invariants that are expensive to get wrong: the idempotency
status transitions including the timeout carve-out, key reuse, and the replay
window that stops a stale intent being replayed as a new payment; `releaseAll()`
dropping all session state at once; the pagination page-counter rollback on
failure; money minor-unit conversion; model parsing; the client-side balance gate
that keeps an unaffordable withdrawal off the wire; and the absolute session cap
that user activity cannot push back.

One thing is knowingly uncovered and needs a code change first, not more tests:
`SecurityConfig` (compile-time `const` values cannot vary within one test binary;
that needs separate `--dart-define` runs).

## Architecture

Feature-first, layered `ui → providers → repositories → (Dio | Hive | secure storage)`.
UI never touches a repository directly. Repositories are the only place `Dio` is
used and convert `DioException` into a typed `ApiException` carrying the server's
`message`, `code` and `data`. Because its `toString()` returns the message, error
handling stays uniform from repository to snackbar, while code that needs the
detail — an `INSUFFICIENT_FUNDS` code and the authoritative balance alongside it —
can branch on the type.

```text
lib/
  core/        config, models, network, providers, routing, security, storage, theme, utils
  features/
    auth/      login + signup, token persistence, session expiry
    home/      dashboard, balance card, deposits-vs-withdrawals chart
    transactions/  deposit, withdraw, transfer sheets; paginated list
    accounts/  directory search
```

Each feature holds `models/ providers/ repositories/ ui/`.

**Session isolation.** Session-scoped providers are `autoDispose` but pinned open
for the life of the session by `ref.keepAliveForSession()`, which registers its
`KeepAliveLink` with a `SessionKeepAliveRegistry`. Logout and session expiry call
`releaseAll()`, closing every link at once so all cached per-user state is dropped
together instead of leaking into the next account.

**Money.** Amounts are held as `int` minor units (kobo) in a `Money` value object.
The API speaks `double`, so conversion happens only at the JSON boundary. Currency
is NGN.

**Reconciliation after a transaction.** On success the auth and pagination
providers are invalidated, so the balance and transaction list are refetched from
the server rather than patched locally.

**Directory search.** Three chained providers: a query notifier updated per
keystroke, a cached copy of the directory, and a search provider that debounces
500 ms and filters client-side to respect API limits. A superseded search
surfaces as an error state, which the UI tolerates.

**Routing.** `go_router` with two routes, `/login` and `/home`. `/home` sits
inside a `ShellRoute` that wraps authenticated screens in the idle-timeout
listener. A redirect reads auth state and returns `null` while auth is loading,
which keeps the login screen from flashing during the startup token check. The
brief said "decide the screens yourself", so deposit, withdraw and transfer are
modal bottom sheets over the dashboard rather than separate routes.

## API

Base URL `https://bankapi.veegil.com/api/v1`. Auth is Bearer JWT, no cookies;
POST bodies are `application/json`. The OpenAPI spec at
`https://bankapi.veegil.com/openapi.json` is the authority on payload shapes, and
`https://bankapi.veegil.com/health` is the health check.

| Method | Path | Auth | Body |
| --- | --- | --- | --- |
| POST | `/auth/signup` | no | `{ phoneNumber, password }` → token |
| POST | `/auth/login` | no | `{ phoneNumber, password }` → token |
| GET | `/auth/me` | yes | current balance |
| GET | `/accounts/list` | yes | phone directory, no balances |
| POST | `/accounts/deposit` | yes | `{ amount }` |
| POST | `/accounts/withdraw` | yes | `{ amount }` |
| POST | `/accounts/transfer` | yes | `{ phoneNumber, amount }` |
| GET | `/transactions` | yes | history, `limit` + `offset` |

The JWT is held in memory only, never written to disk, so it does not survive the
process being killed and a fresh login is required on relaunch. The token's
`expiresIn` is tracked and `getToken()` returns `null` once it has passed. An
`AuthInterceptor` — a `QueuedInterceptor`, so token reads serialize — injects the
bearer token and, on any 401, clears the token and fires the session-expired
handler.

## Idempotency and retry safety

`TransactionRepository._moveMoney` is the single path behind deposit, withdraw and
transfer. In order:

1. Look for an existing **replayable** intent in the Hive cache matching this
   action, amount and recipient. "Replayable" means status `pending` *and*
   recorded within the last five minutes.
2. Reuse that intent's idempotency key if one was found; otherwise generate a
   UUID v4 and write a new `pending` intent to the cache **before** the request.
3. POST with the key passed explicitly in `Options(headers:)`, which bypasses the
   interceptor's auto-injection.
4. On success, mark the intent `confirmed`.
5. On failure, mark it `failed` — **except** on `connectionTimeout` or
   `receiveTimeout`, which leave it `pending`.

Step 5 is the point. A timeout means the request may have reached the server and
moved the money, so the intent stays live; the next attempt at the same
action/amount/recipient finds it and sends the *same* key, letting the server
collapse the duplicate. A non-timeout failure is a definite outcome, so marking it
`failed` takes it out of the replayable set and the next attempt correctly gets a
fresh key.

The five-minute window in step 1 matters as much as the reuse itself. A genuine
retry follows its timeout within seconds, so a short window covers it. Without a
bound, depositing ₦1,000 today would reuse the key from a ₦1,000 deposit that
timed out last week, and the server would collapse a deliberate second deposit as
a duplicate — trading a double charge for a silently dropped payment. Intents
older than the window are left `pending` on disk but are no longer matched.

An `IdempotencyInterceptor` also injects a UUID v4 `Idempotency-Key` on any POST
to an `/accounts/` path that does not already carry one, so the guarantee does not
depend on a future caller remembering.

**What this does not do:** a pending intent is only reused when the user retries
that same action themselves. Nothing re-sends pending intents automatically in the
background, on app launch, or on network recovery, and pending intents are not
surfaced in the UI. Reconciliation is the retry itself, not a sync loop.

## Security

- **Certificate pinning** — `SecurityContext(withTrustedRoots: false)` plus a
  `badCertificateCallback` comparing `sha256(cert.der)` against `CERT_PIN_SHA256`.
  The pinned adapter is installed only when pinning is enabled; an empty pin with
  the callback installed would reject every handshake, which is why the branch
  exists.
- **freeRASP device integrity** — root/jailbreak, hooking frameworks, tampering,
  emulator, debugger, unofficial install source, device binding and passcode
  checks. Every threat callback shows a non-dismissible dialog and force-closes.
- **Screen obfuscation** — the app is wrapped in `SecureApplication`/`SecureGate`
  and blurred in the OS task switcher.
- **Idle session timeout** — five minutes idle, with a ten-minute absolute cap
  regardless of activity. Both account for time spent backgrounded: backgrounding
  records a timestamp and, on resume, either expires the session or restarts with
  the remaining time. Whichever of the three exits fires — idle, absolute cap, or
  a 401 rejecting the token mid-request — the login screen explains which one, in
  a sheet, rather than dropping the user there unannounced.
- **Every payment is authorised** — no withdrawal or transfer reaches the network
  until the user re-proves who they are, naming the amount and recipient in the
  prompt so they approve a specific payment rather than a vague one. With
  biometrics enabled that is Face ID or a fingerprint; otherwise, and whenever a
  biometric fails or is locked out, it falls back to the account password. A
  cancelled prompt abandons the payment silently, because changing your mind is
  not an error. Biometric success authorises on its own — the user already holds a
  valid token, so no password is stored for payments and none is sent.
  Password confirmation posts to `/auth/login` (the only endpoint that checks a
  password) but deliberately discards the token it returns, so confirming a
  payment cannot mint a fresh session and quietly extend the absolute cap.
- **Biometric login is opt-in and account-bound** — enabling it in Settings asks
  for the account password once, verifies it against the server, and only then
  writes it to hardware-backed storage (`biometric_storage`, which gates reads
  behind Face ID / fingerprint and is invalidated by the OS if the enrolled set
  changes). The stored password belongs to exactly one phone number; signing in
  as a different account, or changing the number on the login form, hides the
  biometric button rather than unlocking someone else's credential. Turning the
  toggle off, or a store the OS has invalidated, clears the secret.
- **In-memory token** — the JWT is never written to disk, so it cannot be
  recovered from a device backup or a stolen filesystem image. The tradeoff is
  that closing the app forces a fresh login. Biometric login trades a stored
  password for that convenience; without it, no credential is persisted at all.
- **Encrypted transaction cache** — the Hive box holding pending intents records
  amounts and recipient phone numbers, so it is encrypted with AES. The 32-byte
  key is generated with `Random.secure()` on first launch and held in
  `flutter_secure_storage` (Keychain / Keystore), never in the box itself. A box
  that cannot be decrypted — an upgrade from an unencrypted build, or a restore
  onto a device whose Keychain entry is gone — is discarded and recreated rather
  than failing startup.
- **Session teardown** — `releaseAll()` on logout and expiry, as above.

The first two are release-only by design, as described under
[What a debug build deliberately does not do](#what-a-debug-build-deliberately-does-not-do).

## Accessibility and theming

Material 3 with light and dark themes, following the system setting; colours are
read from theme roles rather than hard-coded. The balance toggle, logout action,
loading indicators and the Load More control carry semantic labels, and the chart
exposes its totals as a text label for screen readers. No accessibility standard
was specified in the brief and the app has not been audited against one.

## Scope and known limitations

Stated plainly, because an overclaim costs more than an omission.

- **Paging is a "Load More" button, not infinite scroll.** `TransactionsPaginationNotifier`
  fetches a page at a time and the list renders a Load More button while
  `hasMore` is true. There is no scroll-position trigger and `visibility_detector`
  is not a dependency.
- **Pending intents are not auto-replayed.** As described above — they are reused
  on the next matching user-initiated attempt, never re-sent in the background.
- **The balance gate is advisory, not authoritative.** The sheets block an amount
  above the known balance before sending anything, but the server remains the
  arbiter: if the local figure is stale, the request goes out, comes back
  `INSUFFICIENT_FUNDS`, and the app corrects the displayed balance from the
  error body rather than pretending it was right.
- **Biometric login is not offered; biometrics authorise payments only.** Signing
  in always takes the password, because the token lives in memory and dies with
  the process — there is no session for a biometric to unlock at launch. Offering
  it would mean storing the password to replay, which is a materially worse
  trade than the one it saves.
- **Biometric enrolment changes are handled by the OS prompt, not by us.** Adding
  a new face or fingerprint does not invalidate anything on our side, since
  nothing is stored behind the biometric; the prompt simply reflects whatever the
  device currently accepts.
- **iOS is configured but not adapted.** Material 3 throughout; no Cupertino
  widgets.
- **The chart categorises by transaction note.** Deposits and withdrawals are
  summed by matching the note field, matching the brief's "deposit and withdrawal
  history" wording rather than a credit/debit split.
- Single currency (NGN), no localization or multi-currency support.
- No push notifications, biometric login, or transaction detail screen.
