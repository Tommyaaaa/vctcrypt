#!/bin/bash
# VCTCrypt - install Finder Quick Actions (macOS, v3.0.0)
#
# Run this once from the DMG (or the unzipped folder):
#   bash "Install Quick Actions.command"
#
# Copies the two .workflow bundles into ~/Library/Services and refreshes the
# Services menu. No admin rights needed.

set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Services"
mkdir -p "$DEST"

count=0
for wf in "$HERE"/"Quick Actions"/*.workflow "$HERE"/*.workflow; do
  [ -d "$wf" ] || continue
  name="$(basename "$wf")"
  rm -rf "$DEST/$name"
  cp -R "$wf" "$DEST/$name"
  echo "Installed: $DEST/$name"
  count=$((count + 1))
done

if [ "$count" -eq 0 ]; then
  echo "No .workflow bundles found next to this script."
  exit 1
fi

# Refresh Finder / Services cache (best effort).
/System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true
killall Finder >/dev/null 2>&1 || true

echo "Done. Right-click a file -> Services -> Encrypt with VCTCrypt / Decrypt with VCTCrypt."
echo "If the entries do not appear: System Settings -> Keyboard -> Keyboard Shortcuts -> Services."
