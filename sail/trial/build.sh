#!/bin/zsh
# Builds the trial app of phase 0. SIGN_AS names a local certificate, so that macOS keeps its permissions after a new build.
set -e
cd "${0:A:h}"
out="${1:-build}"
app="$out/Werf trial.app"
mkdir -p "$app/Contents/MacOS"
swiftc -swift-version 5 -O -o "$app/Contents/MacOS/werf-trial" main.swift
cat > "$app/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>be.nauta.werf-trial</string>
<key>CFBundleName</key><string>Werf trial</string>
<key>CFBundleExecutable</key><string>werf-trial</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.0.1</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
</dict></plist>
EOF
codesign --force --sign "${SIGN_AS:--}" "$app"
echo "$app"
