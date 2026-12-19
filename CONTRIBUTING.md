# Contributing to Nocturne Music

Thanks for helping! Nocturne is a small, focused project: an offline player for your own files.

## Ground rules (what the app will not get)

To keep the app private, simple and F-Droid-friendly, pull requests that add any of the following
will be declined: network access or the `INTERNET` permission, analytics or crash reporters,
ads, accounts, subscriptions, social features, lyrics, proprietary or closed-source SDKs.

## Setup

```bash
bash scripts/bootstrap.sh   # creates android/ and ios/ (first time only)
flutter pub get
flutter analyze
flutter test
```

## Workflow

1. Open an issue first for anything larger than a small fix.
2. Fork, then branch from `main` (`feature/short-name` or `fix/short-name`).
3. Keep changes focused. Follow the existing structure (`services`, `providers`, `screens`, `widgets`).
4. Add or update tests for logic you change. Run `dart format .`, `flutter analyze` and `flutter test`.
5. Open a pull request describing what changed and how you tested it (device/OS).

## Code style

- Format with `dart format`; the project uses `flutter_lints`.
- State lives in Riverpod providers; screens stay thin; file/audio work lives in `services/`.
- Never store absolute file paths in the database (iOS container paths change) - store file names.
- Avoid deprecated Flutter APIs; use `Color.o()` from `core/utils/color_ext.dart` instead of `withOpacity`.

## Never commit secrets

Keystores, `key.properties`, `.p12`, `.mobileprovision` and `.env` files are git-ignored. CI reads
signing material from GitHub Secrets only.

## Licence

By contributing you agree that your contributions are licensed under the MIT License.
