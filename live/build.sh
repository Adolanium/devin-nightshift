#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dest="Nightshift Live.app/Contents"
mkdir -p "$dest/MacOS" "$dest/Resources" build
swiftc -O src/contours.swift -o build/contours
build/contours "$dest/Resources/contours.bin"
cat > "$dest/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>NightshiftLive</string>
<key>CFBundleIdentifier</key><string>local.nightshift.agents.live</string>
<key>CFBundleName</key><string>Nightshift Live</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>7</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
swiftc -O live/*.swift -o "$dest/MacOS/NightshiftLive"
codesign -s - --force "Nightshift Live.app"
