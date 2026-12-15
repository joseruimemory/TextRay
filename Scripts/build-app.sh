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

SRC_ICON="/Users/joserui/Projects/Icon-Library/11-Arsenal-Ray-Guns/mk12_textray_dark.jpg"
if [ -f "$SRC_ICON" ]; then
  TMPDIR_ICON="$(mktemp -d)"
  ICONSET="$TMPDIR_ICON/AppIcon.iconset"
  mkdir -p "$ICONSET"
  swift - "$SRC_ICON" "$TMPDIR_ICON/master.png" <<'SWIFT'
import AppKit
import CoreGraphics
let srcPath = CommandLine.arguments[1]
let dstPath = CommandLine.arguments[2]
guard let img = NSImage(contentsOfFile: srcPath),
      let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { exit(1) }
let size = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let inset: CGFloat = 100
let rect = CGRect(x: inset, y: inset, width: CGFloat(size) - inset * 2, height: CGFloat(size) - inset * 2)
let path = CGPath(roundedRect: rect, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.38])!)
ctx.addPath(path)
ctx.setFillColor(CGColor(colorSpace: cs, components: [0.1, 0.1, 0.1, 1])!)
ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(path)
ctx.clip()
ctx.interpolationQuality = .high
ctx.draw(cg, in: rect)
ctx.restoreGState()
let outCG = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: outCG)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: dstPath))
SWIFT
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$TMPDIR_ICON/master.png" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z $sz2 $sz2 "$TMPDIR_ICON/master.png" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$TMPDIR_ICON"
fi

IDENTITY="${RAYGUN_SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application/ { print $2; exit }')}"
codesign --force --sign "${IDENTITY:--}" --timestamp=none "$APP" >/dev/null
echo "Built $APP (signed: ${IDENTITY:-ad hoc})"
