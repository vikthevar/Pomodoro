#!/bin/zsh
# Builds Pomodoro.app (with its WidgetKit extension) using only the Command Line Tools — no Xcode needed.
# Usage: ./build.sh            -> build/Pomodoro.app
#        ./build.sh install    -> also copies to /Applications and launches it
set -euo pipefail
cd "$(dirname "$0")"

APP_ID="com.lightpomodoro.app"
WIDGET_ID="$APP_ID.widget"
MIN_OS="14.0"
ARCH="$(uname -m)"
TARGET="$ARCH-apple-macos$MIN_OS"
SDK="$(xcrun --show-sdk-path)"

APP="build/Pomodoro.app"
APPEX="$APP/Contents/PlugIns/PomodoroWidget.appex"
rm -rf build && mkdir -p "$APP/Contents/MacOS" "$APPEX/Contents/MacOS"

echo "→ compiling app"
swiftc -O -sdk "$SDK" -target "$TARGET" -parse-as-library \
  Shared/*.swift App/*.swift -o "$APP/Contents/MacOS/Pomodoro"

echo "→ compiling widget"
swiftc -O -sdk "$SDK" -target "$TARGET" -parse-as-library -application-extension -Xlinker -e -Xlinker _NSExtensionMain \
  Shared/*.swift Widget/*.swift -o "$APPEX/Contents/MacOS/PomodoroWidget"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$APP_ID</string>
  <key>CFBundleName</key><string>Pomodoro</string>
  <key>CFBundleDisplayName</key><string>Pomodoro</string>
  <key>CFBundleExecutable</key><string>Pomodoro</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_OS</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
EOF

cat > "$APPEX/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$WIDGET_ID</string>
  <key>CFBundleName</key><string>PomodoroWidget</string>
  <key>CFBundleDisplayName</key><string>Pomodoro</string>
  <key>CFBundleExecutable</key><string>PomodoroWidget</string>
  <key>CFBundlePackageType</key><string>XPC!</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_OS</string>
  <key>NSExtension</key><dict>
    <key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string>
  </dict>
</dict></plist>
EOF

# Widgets must be sandboxed. It reads the shared state file via a read-only home-relative exception.
cat > build/widget.entitlements <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.app-sandbox</key><true/>
  <key>com.apple.security.temporary-exception.files.home-relative-path.read-only</key>
  <array><string>/Library/Application Support/LightPomodoro/</string></array>
</dict></plist>
EOF

echo "→ signing (ad-hoc)"
codesign --force --sign - --entitlements build/widget.entitlements "$APPEX"
codesign --force --sign - "$APP"

echo "✓ built $APP"

if [[ "${1:-}" == "install" ]]; then
  pkill -x Pomodoro 2>/dev/null || true
  rm -rf /Applications/Pomodoro.app
  cp -R "$APP" /Applications/
  open /Applications/Pomodoro.app
  echo "✓ installed to /Applications — add the widget via right-click desktop → Edit Widgets"
fi
