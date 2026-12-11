#!/bin/zsh
# Packages an app bundle into a compressed DMG with a drag-to-Applications link.
# Usage: scripts/make-dmg.sh build/StickyDock.app build/StickyDock.dmg
set -euo pipefail
APP=$1 OUT=$2
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$OUT"
hdiutil create -volname StickyDock -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$OUT" >/dev/null
echo "Created $OUT"
