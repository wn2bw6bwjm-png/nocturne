# Nocturne Music

A minimalist, premium-feeling music player for **your own audio files**. Import tracks,
build playlists and listen completely offline on Android and iOS.

No accounts. No servers. No ads. No subscriptions. No tracking. No lyrics. The release
build of the Android app does not even request the `INTERNET` permission.

> **Status:** first complete version. Dart/Flutter sources, CI and docs are in place.
> The code has **not yet been run on a physical device by the authors of this repository
> snapshot** - see [Testing status](#testing-status) before you rely on it.

## Features

- **Import** one file, many files, or a whole folder (where the platform allows it).
  Files are copied into app-private storage; duplicates are detected by content;
  deleting and re-importing works; a record whose file went missing is restored on re-import.
- **Formats:** MP3, FLAC, WAV, AAC, M4A, OGG, OPUS.
- **Metadata:** title, artist, album, duration and embedded cover art (pure-Dart reader).
  Falls back to the file name. Tracks without art get a generated artwork.
- **Player:** play/pause, next/previous, seek (waveform seek bar), shuffle, repeat one/all,
  queue (reorder, remove, jump), favourites, sleep timer (minutes or end of track, with fade out),
  skip back/forward, automatic next track, resumes the last session after a restart.
- **Background playback:** keeps playing when minimised, locked or while using other apps.
  Controls on the lock screen, Android notification, iOS Control Center, headset and Bluetooth buttons.
- **Library:** All Songs, Artists, Favourites, Recently Played, Recently Added;
  search by title or artist; sort by name, artist, duration or date added.
- **Playlists:** create, rename, delete, add/remove tracks, drag to reorder, play or shuffle.
- **Settings:** player behaviour, sleep-timer defaults, open-source licences.
- **Edit info:** change a track's title and artist from its menu (stored in the app; the audio file is not modified).
- **Design:** dark only. `#09090B` background, `#141418` surfaces, `#1C1C22` cards, `#A78BFA` accent.

### Screenshots

| Home | Player | Library | Playlists |
| ---- | ------ | ------- | --------- |
| _add `docs/screenshots/home.png`_ | _add `docs/screenshots/player.png`_ | _add `docs/screenshots/library.png`_ | _add `docs/screenshots/playlists.png`_ |

## Getting started

### 1. Install Flutter

Follow <https://docs.flutter.dev/get-started/install> and make sure `flutter doctor` is green for
the platforms you want (Android SDK for Android; macOS + Xcode + CocoaPods for iOS).

### 2. Create the platform folders (once)

The repository ships the Dart code and a **bootstrap script** that runs `flutter create` and applies
the Nocturne platform configuration (foreground service, media notification, audio background mode,
permissions, launcher icons):

```bash
git clone <your-fork-url> nocturne-music
cd nocturne-music
bash scripts/bootstrap.sh
```

Commit the generated `android/` and `ios/` folders afterwards - F-Droid and reproducible builds
need them in the repository. The script will not touch them again once bootstrapped.

### 3. Run

```bash
flutter run                 # debug build on a connected device / emulator
flutter analyze
flutter test
```

## Build an APK / AAB (Android)

```bash
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release    # build/app/outputs/bundle/release/app-release.aab
```

Without a keystore the release build is signed with the **debug key** (fine for trying it out, not
for distribution). To sign properly, create a keystore and `android/key.properties`
(both are git-ignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=upload-keystore.jks   # relative to android/app/
```

`scripts/patch_android_signing.py` (run by the bootstrap script) wires this file into
`android/app/build.gradle.kts`.

**Troubleshooting:** if Gradle fails with `checkReleaseAarMetadata ... requires ... compileSdk`, a plugin
is compiled against an older Android API than its androidx dependencies. `scripts/patch_android_compilesdk.py`
(run by the bootstrap script) raises `compileSdk` to 36 for all plugin modules; re-run
`bash scripts/bootstrap.sh` and/or `flutter pub upgrade`.

## Build an IPA (iOS)

Requires a Mac with Xcode.

**Unsigned (build check only):**

```bash
flutter build ios --release --no-codesign
```

An unsigned `.ipa` is **not installable on a normal iPhone**. iOS only runs signed apps; you must
sign it with your own Apple Developer certificate and provisioning profile (or use sideloading tools
that re-sign with your own Apple ID).

**Signed:** open `ios/Runner.xcworkspace` in Xcode, set your Team and a unique bundle identifier
under *Signing & Capabilities*, then:

```bash
flutter build ipa --release     # or: --export-options-plist=ios/ExportOptions.plist
```

## CI/CD (GitHub Actions)

`.github/workflows/build.yml` runs on every push to `main`, on manual dispatch and when a GitHub
Release is published.

| Job | Runner | What it does |
| --- | ------ | ------------ |
| `android` | ubuntu | bootstrap, `flutter analyze`, `flutter test`, `build apk --release`, `build appbundle --release`, uploads APK + AAB (and attaches them to a Release) |
| `ios-unsigned` | macOS | `flutter build ios --release --no-codesign`, packages an unsigned `.ipa`, uploads it as an artifact |
| `ios-signed` | macOS | runs for Releases or when you tick *ios_signed* in the manual run; signs with your certificate + provisioning profile from secrets and uploads the IPA |

Secrets are read from **GitHub repository secrets** only; nothing secret is stored in the repo.

| Secret | Used for |
| ------ | -------- |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | optional Android release signing |
| `IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD` | `.p12` distribution certificate |
| `IOS_PROVISIONING_PROFILE_BASE64` | `.mobileprovision` for your bundle id |
| `IOS_TEAM_ID`, `IOS_EXPORT_METHOD` | `app-store`, `ad-hoc`, `development` or `enterprise` |
| `IOS_SIGN_IDENTITY` (optional) | defaults to `Apple Distribution` |
| `KEYCHAIN_PASSWORD` | any random string for the temporary keychain |

Create a base64 value with `base64 -i file | pbcopy` (macOS) or `base64 -w0 file` (Linux).

## Architecture

```
lib/
  main.dart, app.dart
  core/        theme, constants, utils (formatting, sorting/search/grouping)
  models/      song, album, artist, playlist
  services/    audio_service.dart (just_audio + audio_service handler)
               import_service.dart, metadata_service.dart, storage_service.dart
  providers/   Riverpod: app, library, playlists, player (+ sleep timer)
  screens/     home, library, player, playlists, settings
  widgets/     song_tile, mini_player, album_art, bottom_navigation, sheets, seek bar
platform_overlay/   Android manifest/activity/icon applied by scripts/bootstrap.sh
scripts/            bootstrap + signing helpers
```

Data lives in app-private storage: audio in `music/`, artwork in `covers/`, records in Hive boxes,
preferences in `shared_preferences`. Records store **file names, not absolute paths**, because the
iOS container path changes between launches and updates.

## Technologies

Flutter, Dart, [just_audio](https://pub.dev/packages/just_audio),
[audio_service](https://pub.dev/packages/audio_service), [audio_session](https://pub.dev/packages/audio_session),
[file_picker](https://pub.dev/packages/file_picker), [audio_metadata_reader](https://pub.dev/packages/audio_metadata_reader)
(pure Dart, used instead of `on_audio_query`, which is Android-only and reads the system media store rather than imported files),
[flutter_riverpod](https://pub.dev/packages/flutter_riverpod), [hive](https://pub.dev/packages/hive),
[shared_preferences](https://pub.dev/packages/shared_preferences), [permission_handler](https://pub.dev/packages/permission_handler).

## Testing status

Automated: unit tests for models, sorting/search/grouping, formatting, storage persistence, the
import pipeline (copy, duplicates, re-import, restore, failures) and two widget tests (`flutter test`).

Manual checklist to run on real devices before a release:

- [ ] import 1 file, many files, a folder; MP3/FLAC/WAV/AAC/M4A/OGG/OPUS
- [ ] tags + cover art shown; file without tags falls back to its file name
- [ ] play, pause, seek, next/previous, shuffle, repeat one/all, auto-advance
- [ ] lock screen, notification (Android 13+ asks for permission), Control Center, headset/Bluetooth buttons
- [ ] screen off for 10+ minutes keeps playing; incoming call pauses and resumes
- [ ] playlists: create, rename, reorder, remove, delete
- [ ] kill the app and relaunch: library, playlists, favourites and last position restored
- [ ] delete a file's record while it is in the queue; a missing file is skipped with a message
- [ ] sleep timer (minutes and end of track)

## Contributing & licence

See [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
F-Droid preparation notes: [docs/FDROID.md](docs/FDROID.md).

Released under the [MIT License](LICENSE).
