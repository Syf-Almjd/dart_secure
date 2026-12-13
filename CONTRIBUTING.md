# Contributing to dart_secure

Thanks for helping. This guide keeps changes small, reviewable and green in CI.

## Setup

1. Install Flutter `>=3.29.0` (Dart `>=3.7.0`). CI uses Flutter **3.38.5**; using the same version avoids lockfile surprises.
2. Fork the repository and clone your fork.
3. Fetch dependencies:

   ```sh
   flutter pub get
   ```

## Branch naming

Branch from `master` and use a prefix that says what the change is:

| Prefix | Use for |
| --- | --- |
| `feat/` | new public API or behaviour |
| `fix/` | bug fixes |
| `docs/` | README, CHANGELOG, dartdoc |
| `test/` | tests only |
| `chore/` | tooling, CI, dependency bumps |

Example: `fix/client-validator-url-encoding`.

## Before you open a pull request

Run the same checks CI runs:

```sh
flutter analyze
flutter test
```

Both must pass. If you touch anything under `lib/src/`, add or update a test in `test/`.

## Pull request checklist

- [ ] `flutter analyze` reports no issues
- [ ] `flutter test` passes
- [ ] New or changed behaviour has a test
- [ ] Public API changes are reflected in `README.md` and `example/example.dart`
- [ ] `CHANGELOG.md` has an entry under the next version
- [ ] Security-relevant changes (crypto, auth, validation) explain their threat model in the PR description

## Reporting bugs and requesting features

Use the issue templates under **Issues → New issue**. For security vulnerabilities, do not post exploit details publicly. Open an issue that asks for a private contact first.

## Code style

- Follow `analysis_options.yaml` (`flutter_lints`).
- Keep each feature in its own file under `lib/src/` and export it from `lib/dart_secure.dart`.
- Format with `dart format .`.
