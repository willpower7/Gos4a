#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_DIR="$REPO_ROOT/aosp"
source "$AOSP_DIR/script/common.sh"

KEY_DIR="$REPO_ROOT/keys/sunfish"
KEY_CN="GrapheneOS"
NO_PASS="${NO_PASS:-false}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --key-dir) KEY_DIR="$2"; shift 2 ;;
    --cn) KEY_CN="$2"; shift 2 ;;
    --no-pass) NO_PASS=true; shift ;;
    -h|--help)
      cat <<EOF
Usage: $(basename "$0") [--key-dir <dir>] [--cn <CommonName>] [--no-pass]

Generates GrapheneOS Android 17 release signing keys and 4096-bit AVB key
for sunfish in gitignored keys/sunfish/.
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

mkdir -p "$KEY_DIR"
chmod 700 "$KEY_DIR"
cd "$KEY_DIR"

for key in "${signing_keys[@]}"; do
  if [[ -e "$key.pk8" || -e "$key.x509.pem" ]]; then
    echo "Key $key already exists in $KEY_DIR; skipping"
    continue
  fi
  # AOSP development/tools/make_key exits 1 via its cleanup EXIT trap even on success.
  if [[ "$NO_PASS" == true ]]; then
    printf '\n' | "$AOSP_DIR/development/tools/make_key" "$key" "/CN=$KEY_CN/" || true
  else
    "$AOSP_DIR/development/tools/make_key" "$key" "/CN=$KEY_CN/" || true
  fi
  if [[ ! -s "$key.pk8" || ! -s "$key.x509.pem" ]]; then
    echo "ERROR: make_key failed to create $key.pk8 and $key.x509.pem" >&2
    exit 1
  fi
done

if [[ ! -e avb.pem ]]; then
  if [[ "$NO_PASS" == true ]]; then
    openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -out avb.pem
  else
    openssl genrsa 4096 | openssl pkcs8 -topk8 -scrypt -out avb.pem
  fi
fi

"$AOSP_DIR/external/avb/avbtool.py" extract_public_key --key avb.pem --output avb_pkmd.bin
chmod 600 "$KEY_DIR"/*.pk8 "$KEY_DIR"/avb.pem 2>/dev/null || true

echo "Keys ready in $KEY_DIR:"
ls -la "$KEY_DIR"
