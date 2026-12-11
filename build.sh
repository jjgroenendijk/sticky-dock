#!/bin/zsh
# Builds build/StickyDock.app. Pass "install" to also copy it to ~/Applications.
#
# Set SIGN_IDENTITY to a real code-signing identity (e.g. "Apple Development: …")
# so the Accessibility permission survives rebuilds. With the default ad-hoc
# signature, macOS asks for the permission again after every rebuild.
set -euo pipefail
cd "${0:A:h}"

APP=build/StickyDock.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"
swift scripts/make-icon.swift Resources/logo.svg "$APP/Contents/Resources/AppIcon.icns"

swiftc -O -swift-version 5 \
  -target "$(uname -m)-apple-macos13.0" \
  -o "$APP/Contents/MacOS/StickyDock" \
  Sources/main.swift

codesign --force --sign "${SIGN_IDENTITY:--}" "$APP"
echo "Built $APP"

if [[ "${1:-}" == "install" ]]; then
  mkdir -p ~/Applications
  rm -rf ~/Applications/StickyDock.app
  cp -R "$APP" ~/Applications/
  echo "Installed to ~/Applications/StickyDock.app"
fi
