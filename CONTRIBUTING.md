# Contributing to Dart Secure

1. Fork the repository and create a branch from `master`.
2. Install dependencies: `flutter pub get`.
3. Make your change and add or update tests under `test/`.
4. Run the checks before opening a pull request:
   ```bash
   flutter analyze
   flutter test
   ```
5. Open a pull request describing what changed and why.

Security-sensitive changes (crypto, auth flows) should explain the threat they address. To report a vulnerability, please open a private security advisory on GitHub instead of a public issue.

By contributing you agree that your contributions are licensed under the project's Apache-2.0 license.
