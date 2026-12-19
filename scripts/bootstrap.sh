#!/usr/bin/env bash
# Generates the android/ and ios/ folders with `flutter create` and applies the
# Nocturne platform configuration (background audio, media notification,
# permissions, icons). Safe to re-run: a marker file prevents overwriting
# platform folders that were already bootstrapped (and possibly customised).
#
#   bash scripts/bootstrap.sh
#
# After running it once locally, COMMIT android/ and ios/ - F-Droid and
# reproducible builds need them in the repository.
set -euo pipefail
cd "$(dirname "$0")/.."

ORG="${NOCTURNE_ORG:-dev.nocturne}"
NAME="nocturne_music"
PACKAGE="$ORG.$NAME"

if [ ! -d android ] || [ ! -d ios ]; then
  echo "==> flutter create (android, ios)"
  flutter create --platforms=android,ios --org "$ORG" --project-name "$NAME" \
    --android-language kotlin .
  # `flutter create` adds the counter-app test, which does not match this app.
  if [ -f test/widget_test.dart ] && grep -q "MyApp" test/widget_test.dart; then
    rm test/widget_test.dart
  fi
fi

if [ ! -f android/.nocturne_bootstrapped ]; then
  echo "==> configuring Android"
  cp platform_overlay/android/app/src/main/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
  mkdir -p android/app/src/main/res/drawable
  cp platform_overlay/android/app/src/main/res/drawable/ic_stat_nocturne.xml \
     android/app/src/main/res/drawable/ic_stat_nocturne.xml

  # Replace whatever MainActivity flutter create produced.
  find android/app/src/main -name 'MainActivity.*' -delete
  ACT_DIR="android/app/src/main/kotlin/$(echo "$PACKAGE" | tr . /)"
  mkdir -p "$ACT_DIR"
  sed "s/__PACKAGE__/$PACKAGE/" \
    platform_overlay/android/app/src/main/MainActivity.kt.template > "$ACT_DIR/MainActivity.kt"

  python3 scripts/patch_android_signing.py
  touch android/.nocturne_bootstrapped
fi

# Always applied (idempotent), also to android/ folders that were committed earlier:
# plugins compiled against an old Android API break on newer androidx libraries.
if [ -d android ]; then
  python3 scripts/patch_android_compilesdk.py
fi

if [ ! -f ios/.nocturne_bootstrapped ]; then
  echo "==> configuring iOS"
  python3 scripts/patch_ios_plist.py
  if [ -f ios/Podfile ]; then
    # iOS 13 is the floor for the audio plugins used here.
    sed -i.bak -E "s/^#? ?platform :ios, .*/platform :ios, '13.0'/" ios/Podfile && rm -f ios/Podfile.bak
  fi
  touch ios/.nocturne_bootstrapped
fi

echo "==> pub get"
flutter pub get

if [ ! -f android/.nocturne_icons ]; then
  echo "==> launcher icons"
  dart run flutter_launcher_icons || echo "icon generation failed (non-fatal)"
  touch android/.nocturne_icons
fi

echo "Done. Next: flutter run   (and commit android/ + ios/)"
