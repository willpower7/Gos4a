#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
LOCAL_ENV="$REPO_ROOT/local.env"
UPDATER_CONFIG="$REPO_ROOT/aosp/packages/apps/Updater/res/values/config.xml"

if [[ ! -f "$LOCAL_ENV" ]]; then
  echo "ERROR: $LOCAL_ENV missing. Define OTA_BASE_URL there first." >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$LOCAL_ENV"

if [[ -z "${OTA_BASE_URL:-}" ]]; then
  echo "ERROR: OTA_BASE_URL is empty in $LOCAL_ENV" >&2
  exit 1
fi

if [[ ! -f "$UPDATER_CONFIG" ]]; then
  echo "ERROR: $UPDATER_CONFIG not found" >&2
  exit 1
fi

python3 - "$UPDATER_CONFIG" "$OTA_BASE_URL" <<'PYEOF'
import re
import sys

cfg_path, ota_url = sys.argv[1], sys.argv[2]
with open(cfg_path, 'r', encoding='utf-8') as f:
    text = f.read()

new_text, count = re.subn(
    r'(<string name="url" translatable="false">)[^<]*(</string>)',
    rf'\g<1>{ota_url}\g<2>',
    text,
)
if count != 1:
    raise SystemExit(f"Expected 1 url entry in {cfg_path}, found {count}")

with open(cfg_path, 'w', encoding='utf-8') as f:
    f.write(new_text)
PYEOF

echo "apply-local-updater-url: updated Updater config.xml from local.env"
