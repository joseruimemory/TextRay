#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product TextRayApp
BIN="$(swift build -c release --show-bin-path)"

APP="build/Text Ray.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp -f "$BIN/TextRayApp" "$APP/Contents/MacOS/TextRay"
cp -f Resources/Info.plist "$APP/Contents/Info.plist"

if [ -d Resources/PrivateIcons/AppIcon.icon ]; then
  xcrun actool "$PWD/Resources/PrivateIcons/AppIcon.icon" --compile "$PWD/$APP/Contents/Resources" --platform macosx \
    --minimum-deployment-target 14.0 --app-icon AppIcon \
    --output-partial-info-plist "$(mktemp -d)/partial.plist" >/dev/null
fi
if [ -f Resources/PrivateIcons/AppIcon.icns ]; then
  cp -f Resources/PrivateIcons/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

IDENTITY="${RAYGUN_SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application/ { print $2; exit }')}"
codesign --force --sign "${IDENTITY:--}" --timestamp=none "$APP" >/dev/null
echo "Built $APP (signed: ${IDENTITY:-ad hoc})"
