# Preparing Nocturne Music for F-Droid

> **Nothing here means Nocturne is approved or certified by F-Droid.** Inclusion is decided by the
> F-Droid maintainers after they review the project and a merge request. This document only lists
> what has been prepared and what is left to do.

## What is already compatible

| F-Droid expectation | Status in this repo |
| ------------------- | ------------------- |
| Free / open-source licence | MIT (`LICENSE`) |
| No proprietary SDKs, no Google Play Services, no Firebase | None used. Playback uses just_audio's bundled ExoPlayer (Apache-2.0) on Android |
| No ads, no trackers, no analytics | None |
| No required network access | The Android manifest has no `INTERNET` permission in release |
| Buildable from source | Pure Flutter/Dart, plugins from pub.dev, no prebuilt blobs committed |
| No binary blobs in the repo | Only two PNG icons under `assets/images/` (both generated and reviewable) |
| Store metadata | `fastlane/metadata/android/en-US/` (title, descriptions, changelog, icon) |

Things to double-check yourself before submitting:

- Run F-Droid's scanner locally (`fdroid scanner`) and review every pub.dev dependency's licence
  and its transitive dependencies (`flutter pub deps`).
- Confirm no dependency pulls in a non-free Android library. Re-check after every `flutter pub upgrade`.
- `permission_handler`, `file_picker`, `audio_service`, `just_audio` and `audio_session` are open
  source, but verify their current Android `build.gradle` dependencies at submission time.

## Steps

1. Run `bash scripts/bootstrap.sh` and **commit `android/` and `ios/`** (F-Droid builds from the repo).
2. Publish the repository publicly and tag a release, e.g. `v1.0.0`. The tag's `pubspec.yaml`
   version must match (`1.0.0+1` -> versionName `1.0.0`, versionCode `1`).
3. Add a changelog file `fastlane/metadata/android/en-US/changelogs/<versionCode>.txt` per release.
4. Add real screenshots under `fastlane/metadata/android/en-US/images/phoneScreenshots/`.
5. Fork <https://gitlab.com/fdroid/fdroiddata>, copy `metadata/dev.nocturne.nocturne_music.yml`
   from this repository to `metadata/` in your fork, replace the placeholder URLs and adjust the
   build recipe to the current F-Droid Flutter instructions (see the
   [F-Droid Build Metadata Reference](https://f-droid.org/docs/Build_Metadata_Reference/) and
   existing Flutter apps in fdroiddata).
6. Test the recipe with `fdroid build -v -l dev.nocturne.nocturne_music` using the
   [fdroidserver](https://gitlab.com/fdroid/fdroidserver) tooling.
7. Open a merge request, and answer reviewers' questions. Expect a few iterations.

## Signing note

F-Droid signs the apps it builds with its own key, unless you set up
[reproducible builds](https://f-droid.org/docs/Reproducible_Builds/) with your own signature.
Users cannot switch between a GitHub-released APK (your key) and the F-Droid APK (F-Droid's key)
without uninstalling, so say so in the release notes.

## Anti-features

None are expected: no ads, no tracking, no network, no non-free dependencies. If a review turns
up a non-free dependency, F-Droid will either ask for removal or flag `NonFreeDep`.
