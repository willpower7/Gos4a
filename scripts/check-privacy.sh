#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

FAIL=0

# Determine target files: staged files if inside a commit hook or when staged files exist,
# otherwise all tracked/candidate public files.
mapfile -t FILES < <(git diff --cached --name-only --diff-filter=ACM 2>/dev/null || true)
if [[ ${#FILES[@]} -eq 0 ]]; then
  mapfile -t FILES < <(git ls-files --cached --others --exclude-standard 2>/dev/null | sort)
fi

if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "check-privacy: no files to check"
  exit 0
fi

# Patterns to block from ever entering the public repository
PATTERNS=(
  'BEGIN[A-Z0-9 ]*PRIVATE KEY'
  '/home/[a-zA-Z0-9._-]+'
  '/Users/[a-zA-Z0-9._-]+'
  'ro\.serialno'
  'androidboot\.serialno='
  'adb -s [0-9A-Za-z]{8,}'
  '\.ts\.net'
  '100\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\.[0-9]+\.[0-9]+'
  '@proton\.me'
)

for f in "${FILES[@]}"; do
  [[ -f "$f" ]] || continue
  # Block key/archive extensions if accidentally force-added
  case "$f" in
    keys/*|*.pem|*.pk8|*.key|*.keystore|*.jks|*.p12|*.zip|*.img|local.env|.env)
      echo "PRIVACY/SECRET BLOCK: forbidden file staged/present: $f"
      FAIL=1
      continue
      ;;
  esac

  for pat in "${PATTERNS[@]}"; do
    if grep -nE "$pat" "$f" >/dev/null 2>&1; then
      echo "PRIVACY/SECRET BLOCK: pattern '$pat' matched in $f:"
      grep -nE "$pat" "$f" || true
      FAIL=1
    fi
  done
done

if [[ $FAIL -ne 0 ]]; then
  echo "check-privacy: FAILED"
  exit 1
fi

echo "check-privacy: OK (${#FILES[@]} files checked)"
