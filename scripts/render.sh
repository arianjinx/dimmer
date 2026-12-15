#!/usr/bin/env bash
# Draws Dimmer's surfaces offscreen, without showing a window, through the app's own StatusMenu and SettingsWindow.
# Usage: scripts/render.sh <dir> [language]. Writes into <dir>: icons.png (each glyph on a light and a dark menu bar),
# settings-light.png, settings-dark.png (another tint, steps and a cleared shortcut), settings-conflict-*.png (a shortcut warning), menu-slider-*.png, reset-*.png,
# and prints the menu for each shade. language is one of apps/app/assets/Localizations, en by default.
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -ge 1 ] || { sed -n 2,5p "$0" >&2; exit 2; }
dir=$(mkdir -p "$1" && cd "$1" && pwd)
language=${2:-en}

out=.build/render
app=$out/Render.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
shell=()
for f in apps/app/Sources/Dimmer/*.swift; do [ "$(basename "$f")" = main.swift ] || shell+=("$f"); done
features=(-enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances)
if [ ! -x "$app/Contents/MacOS/render" ] || [ -n "$(find apps/app/Sources scripts/render/main.swift -newer "$app/Contents/MacOS/render")" ]; then
  swiftc -O "${features[@]}" -parse-as-library -module-name ShadeCore -emit-library -static -emit-module \
    -emit-module-path "$out" -o "$out/libShadeCore.a" apps/app/Sources/ShadeCore/*.swift
  swiftc -O "${features[@]}" -default-isolation MainActor -I "$out" -L "$out" -lShadeCore scripts/render/main.swift "${shell[@]}" \
    -o "$app/Contents/MacOS/render"
fi
rm -rf "$app"/Contents/Resources/*.lproj
cp -R apps/app/assets/Localizations/*.lproj "$app/Contents/Resources/"
cat >"$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Dimmer</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleIdentifier</key><string>render.dimmer</string>
  <key>CFBundleExecutable</key><string>render</string>
  <key>CFBundlePackageType</key><string>APPL</string>
</dict>
</plist>
PLIST
"$app/Contents/MacOS/render" "$dir" -AppleLanguages "($language)"
