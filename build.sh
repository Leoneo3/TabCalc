#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out="${OUT:-build}"
app="$out/TabCalc.app"
widget="$app/Contents/PlugIns/TabWidget.appex"
mkdir -p "$widget/Contents/MacOS" "$app/Contents/MacOS" "$app/Contents/Resources" "$out/cache"
export CLANG_MODULE_CACHE_PATH="$out/cache"
for arch in arm64 x86_64; do
  swiftc -target "$arch-apple-macos14.0" Core.swift App.swift -o "$out/App-$arch"
  swiftc -target "$arch-apple-macos14.0" -application-extension -Xlinker -e -Xlinker _NSExtensionMain -module-name TabWidget Core.swift Widget.swift -o "$out/Widget-$arch"
done
lipo -create "$out"/App-{arm64,x86_64} -output "$app/Contents/MacOS/TabCalc"
lipo -create "$out"/Widget-{arm64,x86_64} -output "$widget/Contents/MacOS/TabWidget"
mkdir -p "$out/Icon.iconset"
swift Icon.swift "$out/Icon.iconset" "$app/Contents/Resources/Icon.icns"
cp App.plist "$app/Contents/Info.plist"
cp Widget.plist "$widget/Contents/Info.plist"
codesign --force --sign - --entitlements Widget.entitlements "$widget"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$out/TabCalc.zip"
pkgbuild --component "$app" --install-location /Applications --identifier io.github.leoneo3.tabcalc.pkg --version 1.1.0 "$out/TabCalc.pkg"
