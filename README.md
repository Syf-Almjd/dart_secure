<h1 align="center">Dart Secure</h1>

<p align="center">
  <img src="assets/dartSecure.png" alt="Dart Secure logo" width="200">
</p>

<p align="center">
  <b>A Flutter security toolkit: brute-force lockout, biometric auth, Firebase auth-state routing, AES/Salsa20 helpers and salted hashing in one package.</b>
</p>

<p align="center">
  <a href="https://pub.dev/packages/dart_secure"><img src="https://img.shields.io/pub/v/dart_secure?logo=dart&label=pub.dev" alt="pub version"></a>
  <a href="https://pub.dev/packages/dart_secure/score"><img src="https://img.shields.io/pub/points/dart_secure?logo=dart&label=pub%20points" alt="pub points"></a>
  <img src="https://img.shields.io/badge/Flutter-%3E%3D3.29-02569B?logo=flutter&logoColor=white" alt="Flutter >=3.29">
  <img src="https://img.shields.io/badge/Dart-%3E%3D3.7-0175C2?logo=dart&logoColor=white" alt="Dart >=3.7">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Syf-Almjd/dart_secure" alt="License"></a>
  <img src="https://img.shields.io/github/last-commit/Syf-Almjd/dart_secure" alt="Last commit">
  <a href="https://github.com/Syf-Almjd/dart_secure/stargazers"><img src="https://img.shields.io/github/stars/Syf-Almjd/dart_secure?style=flat&logo=github" alt="Stars"></a>
</p>

---

## What it does

`dart_secure` ([pub.dev](https://pub.dev/packages/dart_secure)) packages several small, commonly needed security building blocks for Flutter apps behind a single import, so you do not have to wire `local_auth`, `encrypt`, `crypto` and `firebase_auth` together yourself each time.

```dart
import 'package:dart_secure/dart_secure.dart';
```

## Features

| Feature | Function / class | What it does |
| --- | --- | --- |
| Temporary lockout | `tempLockUser` | Replaces the current route with a countdown page (back navigation disabled) and then navigates to a page you choose. Intended for throttling repeated failed logins. |
| Auth-state routing | `userAuthMonitor`, `CheckFirebaseAuthentication` | Listens to Firebase Auth and shows the authenticated, unauthenticated, admin (by UID) or blocked-user (by UID list) page. |
| Biometric auth | `biometricAuth`, `AuthenticationStatus`, `BiometricAuthType` | Wraps `local_auth` (fingerprint, face, iris, strong, weak) and returns `successful`, `failed` or `noBiometricAvailable`. |
| AES encryption | `inAppEncrypt` / `inAppDecrypt` | AES with a key of up to 32 chars (padded with `#`) and a random IV stored with the ciphertext as `cipher:iv` (base64). |
| Salsa20 encryption | `symmetricEncrypt` / `symmetricDecryption` | Reversible Salsa20 encryption using a 16-character value. See the security notes below. |
| Hashing | `hashEncrypt` | SHA-256 of `plainText + salt`, returned as a hex string. |
| Client validation | `ClientValidator` | POSTs a client ID to a backend URL you configure and reports whether the app is considered valid. |
| Fallback UI | `ServerDownPage` | Simple "server unreachable" page to pair with client validation. |

## Installation

```yaml
dependencies:
  dart_secure: ^2.0.0
```

```bash
flutter pub get
```

Requires Dart `>=3.7.0 <4.0.0` and Flutter `>=3.29.0`. Dependencies: `local_auth`, `encrypt`, `crypto`, `http`, `firebase_auth`, `firebase_core`.

## Usage

### Temporary lock

```dart
await tempLockUser(
  context,
  time: 60, // seconds, default 30
  afterCountNavigateTo: const LoginPage(),
  lockedPageMessage: 'Too many attempts. Please wait.',
);
```

### Firebase auth-state routing

Requires a configured Firebase project (supply your own `Firebase.initializeApp` options for your app).

```dart
MaterialApp(
  home: userAuthMonitor(
    authenticatedUserPage: const HomePage(),
    unAuthenticatedUserPage: const LoginPage(),
    adminUID: 'your_admin_uid',        // optional
    adminPage: const AdminPage(),      // optional
    blockUID: ['blocked_uid_1'],       // optional
    userBlockedPage: const BlockedPage(),
  ),
);
```

### Biometric authentication

```dart
final status = await biometricAuth(
  biometricAuthType: BiometricAuthType.strong, // optional
  message: 'Confirm it is you',
);
if (status == AuthenticationStatus.successful) {
  // continue
}
```

Platform setup (from `local_auth`):

- **iOS**: add `NSFaceIDUsageDescription` to `Info.plist` to use Face ID.
- **Android**: add `<uses-permission android:name="android.permission.USE_BIOMETRIC"/>` to `AndroidManifest.xml`, and make `MainActivity` extend `FlutterFragmentActivity`.

### Encryption and hashing

```dart
// AES: output format "<base64 cipher>:<base64 iv>"
final cipher = inAppEncrypt(text: "User's Address", key: 'MyUsersAddress');
final plain  = inAppDecrypt(cipherText: cipher, key: 'MyUsersAddress');

// Salsa20: keyIV must be exactly 16 characters
final enc = symmetricEncrypt(text: 'Sensitive Information', keyIV: '1234567890123456');
final dec = symmetricDecryption(cipherText: enc, key: '1234567890123456');

// Salted SHA-256 (hex)
final digest = hashEncrypt(plainText: "User's Address", keyIV: 'MySaltKey1234567');
```

### Client validation

```dart
ClientValidator.setBackendBaseUrl('https://your-backend.example.com/api/validate-app/');
final isValid = await ClientValidator.validateClient(clientId);
if (!isValid) {
  // block access
}
```

`validateClient` returns `false` only when the server answers `200` with a validity flag of `false`. Network errors and non-200 responses return `true` (fail-open by design). If the validity key is missing the result is also `true`.

A runnable snippet lives in [`example/example.dart`](example/example.dart).

## Security notes

Be aware of what each helper is and is not:

- `hashEncrypt` is a single salted SHA-256, not a password-hashing KDF. For storing user passwords prefer a purpose-built algorithm (Argon2, bcrypt, scrypt, PBKDF2) on the server.
- `symmetricEncrypt` / `symmetricDecryption` use a fixed Salsa20 key embedded in the package; the 16-character value you pass only influences the nonce. Treat it as obfuscation, not as confidentiality against an attacker who has the package source.
- `inAppEncrypt` uses AES with a key you supply (padded to 32 chars) and a random IV; use a high-entropy key and keep it out of source control.
- Client-side checks (lockout, validation) can be bypassed by a modified client. Enforce rate limiting and authorization on your server.

## Architecture

```mermaid
flowchart LR
    App["Flutter app"] --> API["package:dart_secure/dart_secure.dart"]

    subgraph Lib["lib/src"]
        Lock["temp_lock_user.dart"]
        Monitor["user_auth_monitor.dart"]
        Bio["biometric_auth.dart"]
        Enc["in_app_encryption.dart"]
        Dec["in_app_decryption.dart"]
        Val["validate_client.dart"]
    end
    UI["lib/ui/server_down_page.dart"]

    API --> Lock
    API --> Monitor
    API --> Bio
    API --> Enc
    API --> Dec
    API --> Val
    API --> UI

    Monitor --> FA["firebase_auth"]
    Bio --> LA["local_auth"]
    Enc --> EN["encrypt + crypto"]
    Dec --> EN
    Val --> HT["http"]
    Val -.->|"POST clientId"| Backend["Your backend"]
```

Auth-state routing decision (`CheckFirebaseAuthentication`):

```mermaid
flowchart TD
    S["Firebase auth state stream"] --> Q1{"Signed in?"}
    Q1 -- "no" --> U["unAuthenticatedUserPage"]
    Q1 -- "yes" --> Q2{"adminPage set and UID equals adminUID?"}
    Q2 -- "yes" --> A["adminPage"]
    Q2 -- "no" --> Q3{"UID in blockUID?"}
    Q3 -- "yes" --> B["userBlockedPage"]
    Q3 -- "no" --> H["authenticatedUserPage"]
```

### Project structure

```text
dart_secure/
├── lib/
│   ├── dart_secure.dart        # public exports
│   ├── src/                    # lockout, auth monitor, biometrics, crypto, client validation
│   └── ui/server_down_page.dart
├── example/example.dart
├── test/                       # round-trip tests for AES, Salsa20 and hashing
├── assets/dartSecure.png
└── CHANGELOG.md
```

## Tech stack

| Layer | Technology |
| --- | --- |
| Language / framework | Dart, Flutter |
| Auth | `firebase_auth`, `firebase_core`, `local_auth` |
| Crypto | `encrypt` (AES, Salsa20), `crypto` (SHA-256) |
| Networking | `http` |
| Quality | `flutter_lints`, `flutter_test` |

## Development

```bash
git clone https://github.com/Syf-Almjd/dart_secure.git
cd dart_secure
flutter pub get
flutter test
```

## Status

Published on pub.dev (v2.0.0, see [CHANGELOG.md](CHANGELOG.md)). Actively usable but small in scope; see the security notes above before relying on it for sensitive data.

## Contributing

Contributions are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Apache License 2.0. See [LICENSE](LICENSE).

## More projects

- [Ravel](https://github.com/Syf-Almjd/Ravel): zero-trust security gateway for LLM agents
- [agentic-clean-coded](https://github.com/Syf-Almjd/agentic-clean-coded): template where people and AI agents ship together
- [flutter_clean_coded](https://github.com/Syf-Almjd/flutter_clean_coded): feature-first Clean Architecture starter
- [uiflow](https://github.com/Syf-Almjd/uiflow): Flutter UI toolkit on pub.dev

## Author

**Saif Almajd** - full-stack, Flutter and AI engineer.
[GitHub](https://github.com/Syf-Almjd) | [LinkedIn](https://www.linkedin.com/in/saif-almajd/)
