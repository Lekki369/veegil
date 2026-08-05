# Veegil Banking Client

**Developer:** Awomewe Olamilekan Oluwatobiloba

## Description
A secure, offline-resilient mobile banking client built with Flutter. This application demonstrates a production-grade Feature-First MVVM architecture, robust Riverpod 3.0+ state management, and strict financial security protocols. 

**Key Engineering Highlights:**
* **Security:** Cryptographically bound JWT storage via `flutter_secure_storage` and SHA-256 SSL Certificate Pinning to prevent MITM interception.
* **Resilience:** Implemented an `IdempotencyInterceptor` alongside local pre-flight caching to guarantee network timeout retries never result in double charges for deposits, withdrawals, or transfers.
* **Performance:** Debounced directory search (`GET /accounts/list`) to respect API limits, and strict session isolation with a polling teardown loop to prevent cross-account data leaks.
* **UX:** Infinite scrolling via `VisibilityDetector`, hook-driven bottom sheets, and modern skeleton loaders.

## How to Run the App

### Prerequisites
* Flutter SDK (Stable Channel)
* Dart 3.x
* An Android Emulator or physical Android/iOS device.

### Build Instructions
1. Clone the repository to your local machine.
2. Navigate to the project root directory.
3. Run the following command to fetch dependencies:
   ```bash
   flutter pub get
