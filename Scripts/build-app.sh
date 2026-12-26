#!/bin/bash
# Builds build/Text Ray.app for Apple silicon only (arm64): `swift build` targets the machine it runs on.
# Signing: set RAYGUN_SIGN_IDENTITY to the Developer ID for a notarisable build; without it the app is signed ad
# hoc, with a warning, so a machine without the identity still builds and tests.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product TextRayApp
BIN="$(swift build -c release --show-bin-path)"

APP="build/Text Ray.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp -f "$BIN/TextRayApp" "$APP/Contents/MacOS/TextRay"
cp -f Resources/Info.plist "$APP/Contents/Info.plist"

# Localisation: the String Catalog (PT-PT source, English) is compiled into <lang>.lproj, as Xcode does. PT-PT is the
# source language, so its table holds only what differs from the keys (plurals); pt gets the same text as pt-PT.
xcrun xcstringstool compile Resources/Localizable.xcstrings --output-directory "$APP/Contents/Resources"
mkdir -p "$APP/Contents/Resources/pt-PT.lproj"
[ -f "$APP/Contents/Resources/pt-PT.lproj/Localizable.strings" ] || \
  printf '/* PT-PT is the source language: the keys are the text. */\n' > "$APP/Contents/Resources/pt-PT.lproj/Localizable.strings"
rm -rf "$APP/Contents/Resources/pt.lproj"
cp -R "$APP/Contents/Resources/pt-PT.lproj" "$APP/Contents/Resources/pt.lproj"

if [ -d Resources/PrivateIcons/AppIcon.icon ]; then
  xcrun actool "$PWD/Resources/PrivateIcons/AppIcon.icon" --compile "$PWD/$APP/Contents/Resources" --platform macosx \
    --minimum-deployment-target 14.0 --app-icon AppIcon \
    --output-partial-info-plist "$(mktemp -d)/partial.plist" >/dev/null
fi
if [ -f Resources/PrivateIcons/AppIcon.icns ]; then
  cp -f Resources/PrivateIcons/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

# The document-type name in English (InfoPlist.strings), next to the catalog's en.lproj.
cp -f Resources/en.lproj/InfoPlist.strings "$APP/Contents/Resources/en.lproj/InfoPlist.strings"

# Hardened runtime and a secure timestamp, as notarisation requires. The identity comes only from the environment.
IDENTITY="${RAYGUN_SIGN_IDENTITY:-}"
if [ -n "$IDENTITY" ]; then
  codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP" >/dev/null
else
  echo "warning: RAYGUN_SIGN_IDENTITY is not set; signing ad hoc (this copy cannot be notarised)" >&2
  codesign --force --options runtime --sign - "$APP" >/dev/null
fi
echo "Built $APP (signed: ${IDENTITY:-ad hoc})"
