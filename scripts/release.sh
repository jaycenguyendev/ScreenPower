#!/usr/bin/env bash
# Builds the release app without a certificate (ad-hoc signature) and packages it:
#   dist/ScreenPower-<version>.dmg     (drag-to-Applications window, see scripts/dmg/)
#   dist/ScreenPower-<version>.zip
#   dist/ScreenPower-<version>.sha256  (checksums of both)
#
# The version is VERSION=1.2.3 when set (set it to the tag you are releasing); otherwise the latest v* tag plus "-dev", for local test builds. The
# build number is the commit count, so it always grows.
set -euo pipefail
cd "$(dirname "$0")/.."
# ".noindex" keeps Spotlight and Launchpad from listing every build as another ScreenPower.

LATEST_TAG=$(git describe --tags --abbrev=0 --match 'v*' 2>/dev/null || echo v0.0.0)
VERSION="${VERSION:-${LATEST_TAG#v}-dev}"
BUILD=$(git rev-list --count HEAD)
NAME="ScreenPower"

command -v xcodegen >/dev/null || { echo "XcodeGen is required: brew install xcodegen" >&2; exit 1; }

echo "==> Tests"
xcodegen generate --quiet
xcodebuild -project "$NAME.xcodeproj" -scheme "$NAME" -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath build.noindex/DerivedData test -quiet

echo "==> Release build $VERSION (build $BUILD, Apple Silicon, ad-hoc signed)"
rm -rf build.noindex/DerivedData/Build/Products/Release dist
xcodebuild -project "$NAME.xcodeproj" -scheme "$NAME" -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath build.noindex/DerivedData \
  MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD" build -quiet

APP="build.noindex/DerivedData/Build/Products/Release/$NAME.app"
codesign --verify --strict "$APP"
BUILT=$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")
[ "$BUILT" = "$VERSION" ] || { echo "App reports version $BUILT, expected $VERSION" >&2; exit 1; }
BUNDLE_ID=$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")
[ "$BUNDLE_ID" = "com.screenpower.app" ] || { echo "Unexpected bundle id $BUNDLE_ID" >&2; exit 1; }
# Debug-only automation must never ship.
if strings "$APP/Contents/MacOS/$NAME" | grep -q "debug-command"; then
  echo "Release binary contains the debug command hook" >&2; exit 1
fi

mkdir -p dist
ditto -c -k --keepParent "$APP" "dist/$NAME-$VERSION.zip"

echo "==> DMG"
# dmgbuild writes the Finder window layout (background, icon positions) without scripting Finder.
DMG_VENV="build.noindex/dmg-venv"
[ -x "$DMG_VENV/bin/dmgbuild" ] || { python3 -m venv "$DMG_VENV" && "$DMG_VENV/bin/pip" install -q "dmgbuild==2.0.0"; }
[ -f scripts/dmg/background.tiff ] || {
  swift scripts/make-dmg-background.swift scripts/dmg
  tiffutil -cathidpicheck scripts/dmg/background.png scripts/dmg/background@2x.png -out scripts/dmg/background.tiff
}
rm -f "dist/$NAME-$VERSION.dmg"
"$DMG_VENV/bin/dmgbuild" -s scripts/dmg/settings.py \
  -D app="$APP" -D icon="$APP/Contents/Resources/AppIcon.icns" \
  "$NAME $VERSION" "dist/$NAME-$VERSION.dmg"

# The app as users get it: copied out of the DMG, its signature must still pass the strict check.
CHECK_MOUNT=$(hdiutil attach -nobrowse -readonly "dist/$NAME-$VERSION.dmg" | awk -F'\t' '/\/Volumes\// {print $NF}')
rm -rf build.noindex/dmg-check && mkdir -p build.noindex/dmg-check && ditto "$CHECK_MOUNT/$NAME.app" "build.noindex/dmg-check/$NAME.app"
hdiutil detach -quiet "$CHECK_MOUNT"
codesign --verify --strict --deep "build.noindex/dmg-check/$NAME.app" || { echo "App copied from the DMG fails codesign --strict" >&2; exit 1; }
rm -rf build.noindex/dmg-check

# A versionless copy keeps https://github.com/<owner>/ScreenPower/releases/latest/download/ScreenPower.dmg stable.
cp "dist/$NAME-$VERSION.dmg" "dist/$NAME.dmg"
(cd dist && shasum -a 256 "$NAME-$VERSION.dmg" "$NAME.dmg" "$NAME-$VERSION.zip" > "$NAME-$VERSION.sha256")

echo "==> Done"
echo "Architectures: $(lipo -archs "$APP/Contents/MacOS/$NAME")"
codesign -dv "$APP" 2>&1 | grep -E '^(Identifier|Signature)='
cat "dist/$NAME-$VERSION.sha256"
