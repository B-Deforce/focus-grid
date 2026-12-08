#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

destination="${1:-$PWD/Focus Grid.app}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
app="$scratch/Focus Grid.app"
cache="${FOCUS_GRID_MODULE_CACHE:-$scratch/cache}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

swiftc -module-cache-path "$cache" -O -target "$(uname -m)-apple-macosx14.0" \
    main.swift FocusTimer.swift TimerView.swift DurationDial.swift -o "$app/Contents/MacOS/Focus Grid"

swift -module-cache-path "$cache" Icon.swift "$app/Contents/Resources/FocusGrid.icns"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDisplayName</key><string>Focus Grid</string>
    <key>CFBundleName</key><string>Focus Grid</string>
    <key>CFBundleExecutable</key><string>Focus Grid</string>
    <key>CFBundleIdentifier</key><string>local.focusgrid.timer</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>FocusGrid</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$app"
mkdir -p "$(dirname "$destination")"
ditto "$app" "$destination"
