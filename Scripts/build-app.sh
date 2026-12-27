#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift build -c release --product FreeTone
app=dist/FreeTone.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/FreeTone" "$app/Contents/MacOS/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/" 2>/dev/null || true
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>FreeTone</string>
  <key>CFBundleIdentifier</key><string>io.github.freetone.app</string>
  <key>CFBundleName</key><string>FreeTone</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleDevelopmentRegion</key><string>pt-BR</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
echo "pronto: $app"
