#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_NUMBER="${1:-}"

if [[ -z "$BUILD_NUMBER" || "$BUILD_NUMBER" == -h || "$BUILD_NUMBER" == --help ]]; then
  echo "Usage: $(basename "$0") <BUILD_NUMBER> [release_dir]" >&2
  exit 2
fi

RELEASE_DIR="${2:-$REPO_ROOT/releases/$BUILD_NUMBER}"
OTA_DIR="$REPO_ROOT/releases/ota"

[[ -d "$RELEASE_DIR" ]] || { echo "ERROR: release dir not found: $RELEASE_DIR" >&2; exit 1; }

mkdir -p "$OTA_DIR"
cp -f "$RELEASE_DIR"/sunfish-ota_update-"$BUILD_NUMBER".zip "$OTA_DIR"/
for inc in "$RELEASE_DIR"/sunfish-incremental-*-"$BUILD_NUMBER".zip; do
  [[ -e "$inc" ]] && cp -f "$inc" "$OTA_DIR"/
done
for ch in stable beta alpha testing; do
  cp -f "$RELEASE_DIR/sunfish-$ch" "$OTA_DIR/sunfish-$ch"
  sed "s/ $ch$/ $ch-security-preview/" "$RELEASE_DIR/sunfish-$ch" > "$OTA_DIR/sunfish-$ch-security-preview"
done

(cd "$OTA_DIR" && sha256sum *.zip sunfish-stable sunfish-beta sunfish-alpha sunfish-testing sunfish-*-security-preview > SHA256SUMS)

echo "==> Staged OTA feed in $OTA_DIR:"
ls -lh "$OTA_DIR"
echo
echo "Channel metadata (sunfish-stable):"
cat "$OTA_DIR/sunfish-stable"
echo
echo "To serve over Tailscale HTTPS:"
echo "  sudo tailscale serve --bg --https=443 --set-path=/ota \"$OTA_DIR\""
