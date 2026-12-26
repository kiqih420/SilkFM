#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT_APP="${1:-$ROOT/dist/SilkFM.app}"
MAC_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"

echo "▶ Building Rust core (libsilkfm_core.a)..."
(cd "$ROOT/core" && cargo build --release)

echo "▶ Compiling SwiftUI macOS app..."
rm -rf "$OUT_APP"
mkdir -p "$OUT_APP/Contents/MacOS" "$OUT_APP/Contents/Resources"
cp "$ROOT/assets/AppIcon.icns" "$OUT_APP/Contents/Resources/AppIcon.icns"

swiftc -O -swift-version 5 -parse-as-library \
  -target "arm64-apple-macosx${MAC_MAJOR}.0" \
  -import-objc-header "$ROOT/include/silkfm_core.h" \
  "$ROOT/macos/SilkFMApp.swift" \
  "$ROOT/core/target/release/libsilkfm_core.a" \
  -framework SwiftUI \
  -framework AppKit \
  -framework AVFoundation \
  -framework CoreImage \
  -framework CoreMedia \
  -framework MediaPlayer \
  -framework Security \
  -framework SystemConfiguration \
  -o "$OUT_APP/Contents/MacOS/SilkFM"

cat > "$OUT_APP/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>SilkFM</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>com.local.silkfm</string>
  <key>CFBundleName</key><string>SilkFM</string>
  <key>CFBundleDisplayName</key><string>SilkFM</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

echo "✓ Built $OUT_APP ($(du -sh "$OUT_APP" | awk '{print $1}'))"
