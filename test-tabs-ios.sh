#!/bin/sh
# Build and install the isolated UIKit acceptance fixture on a booted simulator.
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/FNTabsDemo.app"
mkdir "$app"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.fanqiefn.tabsdemo</string>
<key>CFBundleExecutable</key><string>FNTabsDemo</string>
<key>CFBundleName</key><string>底栏验收</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSRequiresIPhoneOS</key><true/>
<key>UILaunchScreen</key><dict/>
</dict></plist>
PLIST
arch=$(uname -m)
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun --sdk iphonesimulator clang -target "$arch-apple-ios15.0-simulator" -isysroot "$sdk" \
  -fobjc-arc -fblocks -x objective-c Original/*.m tests/tabs-demo.objc \
  -framework UIKit -framework Foundation -framework CoreFoundation -framework QuartzCore \
  -framework CoreGraphics -framework UniformTypeIdentifiers -o "$app/FNTabsDemo"
xcrun simctl install booted "$app"
xcrun simctl launch booted local.fanqiefn.tabsdemo
