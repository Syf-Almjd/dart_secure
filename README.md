<p align="center">
  <img src="assets/dartSecure.png" alt="Dart Secure" width="480">
</p>

<p align="center">
  <a href="https://pub.dev/packages/dart_secure"><img src="https://img.shields.io/pub/v/dart_secure?label=pub.dev&logo=dart" alt="pub.dev version"></a>
  <a href="https://github.com/Syf-Almjd/dart_secure/actions/workflows/ci.yml"><img src="https://github.com/Syf-Almjd/dart_secure/actions/workflows/ci.yml/badge.svg?branch=master" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0"></a>
</p>

**Dart Secure is a Flutter package that bundles common app-side security helpers (biometric login, Firebase auth gating, temporary lockout, client validation and data encryption) behind a small function-based API.**

Used by 700+ active users.

## Why this exists

Most Flutter apps rebuild the same security plumbing: ask for a fingerprint, send signed-out users back to the login screen, slow down repeated failed logins, block a revoked client build, and keep a few sensitive strings out of plain text. Each of those means picking a package, reading its platform notes, and writing glue code. `dart_secure` wraps `local_auth`, `firebase_auth`, `encrypt`, `crypto` and `http` behind one import, so each of those tasks is a single function call or widget.

It is a convenience layer, not a cryptography library. Read [Security considerations](#security-considerations) before you use the encryption helpers for anything sensitive.

## Contents

- [Features](#features)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Usage](#usage)
- [Example app](#example-app)
- [Project structure](#project-structure)
- [Security considerations](#security-considerations)
- [Testing](#testing)
- [Limitations and known issues](#limitations-and-known-issues)
- [Contributing](#contributing)
- [License](#license)

## Features

### Implemented

Every item below is exported from `package:dart_secure/dart_secure.dart` and backed by code in `lib/`.

| Feature | Public API | Source | Built on |
| --- | --- | --- | --- |
| Biometric authentication | `biometricAuth()`, `AuthenticationStatus`, `BiometricAuthType` | `lib/src/biometric_auth.dart` | `local_auth` |
| Firebase auth state gating (signed-in / signed-out / admin / blocked UID routing) | `userAuthMonitor()`, `CheckFirebaseAuthentication` | `lib/src/user_auth_monitor.dart` | `firebase_auth` |
| Temporary user lockout screen with countdown (back navigation disabled) | `tempLockUser()` | `lib/src/temp_lock_user.dart` | Flutter `Navigator`, `PopScope` |
| AES encryption and decryption with a random IV per call | `inAppEncrypt()`, `inAppDecrypt()` | `lib/src/in_app_encryption.dart`, `lib/src/in_app_decryption.dart` | `encrypt` (AES, default SIC/CTR mode, PKCS7) |
| Salsa20 reversible encoding | `symmetricEncrypt()`, `symmetricDecryption()` | same as above | `encrypt` (Salsa20) |
| Salted SHA-256 hashing | `hashEncrypt()` | `lib/src/in_app_encryption.dart` | `crypto` |
| Remote client validation (kill switch for an app build) | `ClientValidator.setBackendBaseUrl()`, `ClientValidator.validateClient()` | `lib/src/validate_client.dart` | `http` |
| "Server is down" screen | `ServerDownPage` | `lib/ui/server_down_page.dart` | Flutter Material |

### Planned / experimental

Nothing below is implemented yet. These are gaps found while reading the code, listed so nobody mistakes them for features.

- **Not implemented:** persisting the temporary lock across app restarts. The lock lives only in the navigation stack.
- **Not implemented:** counting failed login attempts. `tempLockUser()` locks when you call it; deciding when to call it is up to your app.
- **Not implemented:** caller-supplied keys for `symmetricEncrypt()`. The Salsa20 key is currently fixed inside the package (see [Security considerations](#security-considerations)).
- **Not implemented:** a slow password hash (PBKDF2, bcrypt, scrypt, Argon2). `hashEncrypt()` is one round of SHA-256.
- **Experimental:** `ClientValidator` defaults to a hard-coded backend URL and *fails open*. Treat it as a soft kill switch, not an access control.
- **Unknown:** platform support beyond Android and iOS. The repository has desktop and web runner folders from the Flutter template, but only Android and iOS setup is documented and nothing is tested on other platforms.

## Architecture

The package has no internal state management layer. Each feature is a top-level function, a widget, or a static class that calls straight into one third-party package. There is no shared service, no dependency injection, and the features do not depend on each other.

```mermaid
flowchart LR
    App["Your Flutter app"] --> Entry["package:dart_secure/dart_secure.dart"]

    subgraph lib["lib/"]
        Entry --> Bio["src/biometric_auth.dart<br/>biometricAuth()"]
        Entry --> Mon["src/user_auth_monitor.dart<br/>userAuthMonitor()<br/>CheckFirebaseAuthentication"]
        Entry --> Lock["src/temp_lock_user.dart<br/>tempLockUser()"]
        Entry --> Enc["src/in_app_encryption.dart<br/>inAppEncrypt() · symmetricEncrypt() · hashEncrypt()"]
        Entry --> Dec["src/in_app_decryption.dart<br/>inAppDecrypt() · symmetricDecryption()"]
        Entry --> Val["src/validate_client.dart<br/>ClientValidator"]
        Entry --> Down["ui/server_down_page.dart<br/>ServerDownPage"]
    end

    Bio --> LocalAuth[("local_auth")]
    Mon --> FirebaseAuth[("firebase_auth<br/>authStateChanges()")]
    Lock --> Nav[("Flutter Navigator<br/>+ PopScope")]
    Enc --> Encrypt[("encrypt<br/>AES / Salsa20")]
    Enc --> Crypto[("crypto<br/>SHA-256")]
    Dec --> Encrypt
    Val --> Http[("http<br/>POST baseUrl + clientId")]
```

How the two stateful pieces behave:

- **`userAuthMonitor`** returns a `CheckFirebaseAuthentication` widget that listens to `FirebaseAuth.instance.authStateChanges()` in a `StreamBuilder`. A signed-in user whose UID equals `adminUID` gets `adminPage`; a UID in `blockUID` gets `userBlockedPage` (or the text "You are blocked!"); any other signed-in user gets `authenticatedUserPage`; a signed-out user gets `unAuthenticatedUserPage`.
- **`tempLockUser`** calls `Navigator.pushReplacement` with a private countdown page. The page wraps itself in `PopScope(canPop: false)`, counts down once per second from a `Stream<int>`, and at zero calls `pushReplacement` again with `afterCountNavigateTo`.

## Tech stack

Versions are the constraints in [`pubspec.yaml`](pubspec.yaml) at package version **2.0.0**.

| | Constraint |
| --- | --- |
| Dart SDK | `>=3.7.0 <4.0.0` |
| Flutter | `>=3.29.0` |
| `local_auth` | `^3.0.1` |
| `firebase_auth` | `^6.5.3` |
| `firebase_core` | `^4.11.0` |
| `encrypt` | `^5.0.3` |
| `crypto` | `^3.0.7` |
| `http` | `^1.6.0` |
| `flutter_lints` (dev) | `^4.0.0` |
| `flutter_test` (dev) | SDK |

## Getting started

### Prerequisites

- Flutter `>=3.29.0` with Dart `>=3.7.0 <4.0.0` (from `pubspec.yaml`). CI runs on Flutter 3.38.5, the version this repository is verified against. See [Known issues](#limitations-and-known-issues) about the committed lockfile.
- For `userAuthMonitor`: a Firebase project configured for your app, and `Firebase.initializeApp()` called before the widget is built.
- For `biometricAuth`: the platform setup below.

### Install

```yaml
dependencies:
  dart_secure: ^2.0.0
```

```sh
flutter pub get
```

```dart
import 'package:dart_secure/dart_secure.dart';
```

### Platform setup for biometrics

These steps come from the `local_auth` plugin, which `biometricAuth()` wraps.

**iOS:** add a Face ID usage string to `ios/Runner/Info.plist`:

```xml
<key>NSFaceIDUsageDescription</key>
<string>Why is my app authenticating using Face ID?</string>
```

**Android:**

- Your activity must extend `FlutterFragmentActivity` instead of `FlutterActivity` (in `MainActivity.kt`/`.java`, or in `AndroidManifest.xml` if you use the activity directly).
- Add the biometric permission to `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
```

### Working on this repository

```sh
git clone https://github.com/Syf-Almjd/dart_secure.git
cd dart_secure
flutter pub get
flutter analyze
flutter test
```

## Usage

### Biometric authentication

```dart
final status = await biometricAuth(
  message: 'Confirm it is you',
  biometricOnly: true,                       // do not fall back to device PIN
  biometricAuthType: BiometricAuthType.strong, // optional: require a specific type
);

if (status == AuthenticationStatus.successful) {
  // continue
} else if (status == AuthenticationStatus.noBiometricAvailable) {
  // fall back to password login
} else {
  // AuthenticationStatus.failed: let the user retry
}
```

Other options: `stickyAuth` (passed to `local_auth` as `persistAcrossBackgrounding`) and `sensitiveTransaction`. `userErrorDialogs` is deprecated and ignored since `local_auth` 3.0.0. Any exception from `local_auth` is reported as `AuthenticationStatus.failed`.

### Firebase auth gating

```dart
MaterialApp(
  home: userAuthMonitor(
    authenticatedUserPage: const HomePage(),
    unAuthenticatedUserPage: const LoginPage(),
    adminUID: 'your_admin_uid',        // optional
    adminPage: const AdminPage(),      // optional
    blockUID: const ['blocked_uid_1'], // optional
    userBlockedPage: const BlockedPage(), // optional
  ),
);
```

### Temporary lockout

```dart
// Call this from your own failed-login logic.
await tempLockUser(
  context,
  time: 60,                                  // seconds, default 30
  afterCountNavigateTo: const LoginPage(),   // required
  lockedPageMessage: 'Too many attempts. Try again shortly.',
);
```

The current route is replaced, so the user cannot navigate back past the lock screen.

### Encryption and hashing

```dart
// AES. Key: up to 32 characters (padded with '#'). Output: "<ciphertext>:<iv>" in base64.
final cipher = inAppEncrypt(text: "User's address", key: 'MyAppKey');
final plain  = inAppDecrypt(cipherText: cipher, key: 'MyAppKey');

// Salsa20. keyIV must be exactly 16 characters. Not confidential, see below.
final encoded = symmetricEncrypt(text: 'Sensitive data', keyIV: '1234567890123456');
final decoded = symmetricDecryption(cipherText: encoded, key: '1234567890123456');

// SHA-256 of plainText + keyIV, as a 64-character hex string.
final digest = hashEncrypt(plainText: 'value', keyIV: 'salt');
```

Invalid key lengths and malformed ciphertext throw `ArgumentError`.

### Client validation

```dart
ClientValidator.setBackendBaseUrl('https://your-backend.example.com/validate-app/');

final allowed = await ClientValidator.validateClient('client-id');
if (!allowed) {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute(builder: (_) => const ServerDownPage()),
  );
}
```

`validateClient` sends `POST <baseUrl><clientId>` with no body and reads `isAppValid` (or the legacy key `isAppVaild`) from a JSON response:

| Server response | Result |
| --- | --- |
| 200 with `isAppValid: true` | `true` |
| 200 with `isAppValid: false` | `false` |
| 200 without the key | `true` |
| Any non-200 status | `true` |
| Network error or invalid JSON | `true` |

Only an explicit `false` from the server blocks the client.

## Example app

[`example/example.dart`](example/example.dart) calls the public API for real:

- `main()` runs `inAppEncrypt`/`inAppDecrypt`, `symmetricEncrypt`/`symmetricDecryption` and `hashEncrypt`, and prints the results with `debugPrint`.
- `DartSecureExampleApp` uses `userAuthMonitor` as the app's home, with placeholder admin, blocked, home and login pages.
- `getBiometric()` and `tempLockThisUser()` show `biometricAuth` and `tempLockUser` calls. They are defined but not wired to a button.

The example is a single file with no `pubspec.yaml` of its own. `flutter analyze` at the repository root checks it. To run it you need a Flutter app with Firebase configured, and a call to `Firebase.initializeApp()` added before `runApp`. The example does not include one.

## Project structure

```
dart_secure/
├── lib/
│   ├── dart_secure.dart            # public entry point (exports only)
│   ├── src/
│   │   ├── biometric_auth.dart     # biometricAuth, AuthenticationStatus, BiometricAuthType
│   │   ├── user_auth_monitor.dart  # userAuthMonitor, CheckFirebaseAuthentication
│   │   ├── temp_lock_user.dart     # tempLockUser + private countdown page
│   │   ├── in_app_encryption.dart  # inAppEncrypt, symmetricEncrypt, hashEncrypt
│   │   ├── in_app_decryption.dart  # inAppDecrypt, symmetricDecryption
│   │   └── validate_client.dart    # ClientValidator
│   └── ui/
│       └── server_down_page.dart   # ServerDownPage
├── example/
│   └── example.dart                # usage example
├── test/
│   ├── dart_secure_test.dart            # encryption round-trips, hash
│   ├── encryption_validation_test.dart  # key/IV validation, IV randomness, SHA-256 vector
│   ├── client_validator_test.dart       # ClientValidator with a mocked HTTP client
│   ├── widgets_test.dart                # ServerDownPage, tempLockUser countdown
│   └── widget_test.dart                 # placeholder
├── assets/dartSecure.png           # logo
├── android/ ios/ macos/ linux/ windows/ web/   # Flutter template runner folders
├── .github/                        # CI workflow, issue and PR templates
├── analysis_options.yaml           # flutter_lints
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE                         # Apache License 2.0
└── pubspec.yaml
```

## Security considerations

These notes describe what the code does today. Read them before you rely on a helper for sensitive data.

**What the code does well**

- `inAppEncrypt` generates a new 16-byte IV with `IV.fromSecureRandom` on every call and stores it with the ciphertext, so the same input encrypts differently each time.
- Key length, keyIV length and ciphertext format are checked, and bad values throw `ArgumentError` instead of silently producing output.
- `tempLockUser` replaces the route and blocks back navigation with `PopScope(canPop: false)`.
- `biometricAuth` turns plugin exceptions into `AuthenticationStatus.failed`, so an error never counts as a successful login.

**What to be careful about**

- **`symmetricEncrypt` is not confidential.** The 32-byte Salsa20 key is a constant in `lib/src/in_app_encryption.dart` and `lib/src/in_app_decryption.dart`, the same for every app that uses the package. Only the first 8 characters of `keyIV` are used, as the nonce. Anyone with the package source and those 8 characters can decrypt. Two messages encrypted with the same `keyIV` share a keystream. Treat this as obfuscation only.
- **`inAppEncrypt` keys are not derived.** The key is padded to 32 characters with `#`; there is no key derivation function. A short or guessable key gives weak AES-256. The mode is the `encrypt` package default (SIC/CTR with PKCS7 padding) with no MAC, so tampering with the ciphertext is not detected.
- **`hashEncrypt` is not a password hash.** It is a single SHA-256 of `plainText + keyIV`. That is fast, which makes brute force cheap. For passwords, use a slow KDF on the server.
- **`ClientValidator` fails open.** Network errors, server errors and missing keys all return `true`. The default base URL is `https://vapp.alaqsa.tech/api/validate-app/`, so call `setBackendBaseUrl` with your own server. `clientId` is appended to the URL without encoding.
- **`tempLockUser` is a UI lock only.** Restarting the app clears it. Enforce rate limits on your backend too.
- **`userAuthMonitor` routing is client-side.** Admin and blocked UIDs are checked in the app. Back them with Firebase security rules or server checks; a modified client can skip a UI gate.

## Testing

```sh
flutter test
```

| File | What it covers |
| --- | --- |
| `test/dart_secure_test.dart` | AES and Salsa20 round-trips; SHA-256 output is deterministic and 64 hex characters |
| `test/encryption_validation_test.dart` | random IV per AES call; 32-character key limit; malformed ciphertext rejected; Unicode round-trip; Salsa20 keyIV length check and determinism; only the first 8 keyIV characters are used; SHA-256 known-answer vector; salt changes the digest |
| `test/client_validator_test.dart` | request URL and method; valid, invalid and legacy `isAppVaild` responses; fail-open on a missing key, non-200 status and network error (uses `http.runWithClient` with `MockClient`) |
| `test/widgets_test.dart` | `ServerDownPage` content and no back button; `tempLockUser` countdown and navigation to the target page |
| `test/widget_test.dart` | placeholder, asserts `true` |

Not covered by tests: `biometricAuth` (needs a `local_auth` platform mock) and `userAuthMonitor` (needs a Firebase Auth mock). There is no coverage threshold. `coverage/lcov.info` is a committed artifact from an earlier run and is not regenerated by CI.

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs `flutter analyze` and `flutter test` on every push and pull request, on Flutter 3.38.5.

## Limitations and known issues

- **Encryption helpers are weaker than their names suggest.** See [Security considerations](#security-considerations): fixed Salsa20 key, no KDF or MAC for AES, single-round SHA-256.
- **The committed `pubspec.lock` needs a newer toolchain than `pubspec.yaml` says.** The lockfile records `dart: ">=3.10.0 <4.0.0"` and `flutter: ">=3.38.0"`, while `pubspec.yaml` allows Flutter `>=3.29.0`. Working on this repository with an older Flutter may need a fresh `flutter pub get`. App developers who depend on the package are not affected, because pub ignores a dependency's lockfile.
- **Dependencies are behind.** `flutter pub outdated` lists newer major versions of `firebase_core` (5.x) and `flutter_lints` (6.x), among others.
- **The repository was created from the Flutter app template.** `.metadata` says `project_type: app`, and the `android/`, `ios/`, `macos/`, `linux/`, `windows/` and `web/` runner folders are template output, not platform implementations.
- **Platform support is not verified.** Only Android and iOS setup is documented. Desktop and web behaviour has not been tested.
- **`firebase_auth` and `firebase_core` are hard dependencies**, even for apps that only want the encryption helpers.
- **The example cannot run as-is.** It has no `pubspec.yaml` and does not call `Firebase.initializeApp()`.
- **The version history has gaps.** `pubspec.yaml` is at 2.0.0; `CHANGELOG.md` goes from 1.5.0 back to 0.6.5, and older README release notes listed a 0.6.6.
- `test/widget_test.dart` is a placeholder that always passes.

## Contributing

Bug reports, fixes and docs improvements are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for setup, branch naming and the PR checklist. Please use the issue templates when you open an issue.

For a security vulnerability, do not open a public issue with exploit details. Open an issue that asks the maintainer for a private contact.

## License

Released under the [Apache License 2.0](LICENSE).
