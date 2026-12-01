#!/bin/bash
# Builds "October30 Native.saver" (arm64) into build/. Needs Xcode Command Line Tools.
# Usage: ./build.sh [--install]
set -euo pipefail
cd "$(dirname "$0")"
OUT="build/October30 Native.saver"
rm -rf build && mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
clang -bundle -fobjc-arc -O2 -arch arm64 -mmacosx-version-min=11.0 \
  -framework Cocoa -framework ScreenSaver -framework WebKit \
  -o "$OUT/Contents/MacOS/October30" src/October30View.m
cp src/Info.plist "$OUT/Contents/Info.plist"
cp -R resources/html "$OUT/Contents/Resources/html"
sips -s format png resources/thumbnail.tiff --out "$OUT/Contents/Resources/thumbnail@2x.png" >/dev/null
sips -s format png -z 58 90 resources/thumbnail.tiff --out "$OUT/Contents/Resources/thumbnail.png" >/dev/null
xattr -cr "$OUT"
codesign --force --sign - "$OUT"
echo "Built $OUT"
if [ "${1:-}" = "--install" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST" && rm -rf "$DEST/October30 Native.saver" && cp -R "$OUT" "$DEST/"
  killall legacyScreenSaver 2>/dev/null || true
  echo "Installed to $DEST"
fi
