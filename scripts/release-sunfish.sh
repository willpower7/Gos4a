#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_DIR="$REPO_ROOT/aosp"

BUILD_NUMBER="${1:-}"
if [[ -z "$BUILD_NUMBER" || "$BUILD_NUMBER" == -h || "$BUILD_NUMBER" == --help ]]; then
  cat <<EOF
Usage: $(basename "$0") <BUILD_NUMBER> [options]

Options:
  --key-dir <dir>            Signing key directory (default: keys/sunfish)
  --out-dir <dir>            Release output directory (default: releases/<BUILD_NUMBER>)
  --target-files <zip>       Input unsigned target_files zip
  --otatools <dir|zip>       Unpacked otatools dir or otatools.zip
  --prev-target-files <zip>  Previous signed target_files zip for delta OTA
  --s2-firmware-dir <dir>    Optional S2 directory containing bootloader.img/radio.img
EOF
  exit 2
fi
shift

KEY_DIR="$REPO_ROOT/keys/sunfish"
OUT_DIR="$REPO_ROOT/releases/$BUILD_NUMBER"
TARGET_FILES_IN="$AOSP_DIR/out/target/product/sunfish/obj/PACKAGING/target_files_intermediates/sunfish-target_files.zip"
OTATOOLS_SRC="$REPO_ROOT/out-flash/otatools"
OTATOOLS_ZIP="$AOSP_DIR/out/soong/.intermediates/build/make/tools/otatools_package/otatools-package/linux_glibc_x86_64/gen/otatools.zip"
PREV_TARGET_FILES=""
S2_FW_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --key-dir) KEY_DIR="$2"; shift 2 ;;
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    --target-files) TARGET_FILES_IN="$2"; shift 2 ;;
    --otatools) OTATOOLS_SRC="$2"; shift 2 ;;
    --prev-target-files) PREV_TARGET_FILES="$2"; shift 2 ;;
    --s2-firmware-dir) S2_FW_DIR="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -f "$TARGET_FILES_IN" ]] || { echo "ERROR: missing target_files: $TARGET_FILES_IN" >&2; exit 1; }
[[ -d "$KEY_DIR" ]] || { echo "ERROR: missing key dir: $KEY_DIR (run scripts/generate-keys-sunfish.sh first)" >&2; exit 1; }
[[ -f "$KEY_DIR/avb.pem" && -f "$KEY_DIR/avb_pkmd.bin" ]] || { echo "ERROR: missing avb.pem / avb_pkmd.bin in $KEY_DIR" >&2; exit 1; }

KEY_DIR="$(realpath -m "$KEY_DIR")"
OUT_DIR="$(realpath -m "$OUT_DIR")"
TARGET_FILES_IN="$(realpath -m "$TARGET_FILES_IN")"
OTATOOLS_SRC="$(realpath -m "$OTATOOLS_SRC")"
if [[ -n "$PREV_TARGET_FILES" ]]; then
  PREV_TARGET_FILES="$(realpath -m "$PREV_TARGET_FILES")"
fi
if [[ -n "$S2_FW_DIR" ]]; then
  S2_FW_DIR="$(realpath -m "$S2_FW_DIR")"
fi

WORK_KEYS="$(mktemp -d /dev/shm/sunfish-release-keys.XXXXXXXXXX)"
WORK_STAGE="$(mktemp -d)"
cleanup() {
  rm -rf "$WORK_KEYS" "$WORK_STAGE"
}
trap cleanup EXIT

cp "$KEY_DIR"/* "$WORK_KEYS"/
"$AOSP_DIR/script/decrypt-keys" "$WORK_KEYS"

if [[ -f "$OTATOOLS_ZIP" && ( ! -d "$OTATOOLS_SRC/bin" || "$OTATOOLS_ZIP" -nt "$OTATOOLS_SRC/bin/sign_target_files_apks" ) ]]; then
  echo "==> Refreshing otatools in $WORK_STAGE/otatools"
  unzip -q "$OTATOOLS_ZIP" -d "$WORK_STAGE/otatools"
  OTATOOLS_BIN_ROOT="$WORK_STAGE/otatools"
elif [[ -f "$OTATOOLS_SRC" ]]; then
  unzip -q "$OTATOOLS_SRC" -d "$WORK_STAGE/otatools"
  OTATOOLS_BIN_ROOT="$WORK_STAGE/otatools"
elif [[ -d "$OTATOOLS_SRC/bin" ]]; then
  OTATOOLS_BIN_ROOT="$OTATOOLS_SRC"
else
  echo "ERROR: could not locate otatools dir or zip" >&2
  exit 1
fi

export PATH="$OTATOOLS_BIN_ROOT/bin:$AOSP_DIR/prebuilts/build-tools/linux-x86/bin:$AOSP_DIR/prebuilts/build-tools/path/linux-x86:$PATH"

mkdir -p "$OUT_DIR"
SIGNED_TARGET_FILES="$OUT_DIR/sunfish-target_files-$BUILD_NUMBER.zip"
OTA_ZIP="$OUT_DIR/sunfish-ota_update-$BUILD_NUMBER.zip"
IMG_ZIP="$OUT_DIR/sunfish-img-$BUILD_NUMBER.zip"
FACTORY_ZIP="$OUT_DIR/sunfish-factory-$BUILD_NUMBER.zip"

EXTRA_SIGN_ARGS=(
  -o
  -d "$WORK_KEYS"
  --avb_vbmeta_key "$WORK_KEYS/avb.pem"
  --avb_vbmeta_algorithm SHA256_RSA4096
  --avb_vbmeta_system_key "$WORK_KEYS/avb.pem"
  --avb_vbmeta_system_algorithm SHA256_RSA4096
  --extra_apks AdServicesApk.apk="$WORK_KEYS/releasekey"
  --extra_apks Bluetooth.apk="$WORK_KEYS/bluetooth"
  --extra_apks BluetoothLegacyMigration.apk="$WORK_KEYS/bluetooth"
  --extra_apks com.android.appsearch.apk.apk="$WORK_KEYS/releasekey"
  --extra_apks FederatedCompute.apk="$WORK_KEYS/releasekey"
  --extra_apks HealthConnectBackupRestore.apk="$WORK_KEYS/releasekey"
  --extra_apks HealthConnectController.apk="$WORK_KEYS/releasekey"
  --extra_apks OsuLogin.apk="$WORK_KEYS/releasekey"
  --extra_apks SafetyCenterResources.apk="$WORK_KEYS/releasekey"
  --extra_apks ServiceConnectivityResources.apk="$WORK_KEYS/releasekey"
  --extra_apks ServiceUwbResources.apk="$WORK_KEYS/releasekey"
  --extra_apks ServiceWifiResources.apk="$WORK_KEYS/releasekey"
  --extra_apks TelecomServiceResources.apk="$WORK_KEYS/releasekey"
  --extra_apks TelecomUi.apk="$WORK_KEYS/releasekey"
  --extra_apks WebAppService.apk="$WORK_KEYS/releasekey"
  --extra_apks WifiDialog.apk="$WORK_KEYS/releasekey"
)

# Map all non-presigned APEXes listed in META/apexkeys.txt
while IFS= read -r apex_name; do
  [[ -n "$apex_name" ]] || continue
  EXTRA_SIGN_ARGS+=(
    --extra_apks "$apex_name=$WORK_KEYS/releasekey"
    --extra_apex_payload_key "$apex_name=$WORK_KEYS/avb.pem"
  )
done < <(unzip -p "$TARGET_FILES_IN" META/apexkeys.txt | grep -v 'container_certificate="PRESIGNED"' | sed -E 's/name="([^"]+)".*/\1/' | sort -u)

# On userdebug test builds, also map test-only APKs if present in apkcerts.txt
for test_apk in CarAppGridTestApp.apk PackageManagerTestApexApp.apk RangingTestApp.apk shell-as-test-app.apk; do
  if unzip -p "$TARGET_FILES_IN" META/apkcerts.txt | grep -q "name=\"$test_apk\""; then
    EXTRA_SIGN_ARGS+=(--extra_apks "$test_apk=$WORK_KEYS/releasekey")
  fi
done

echo "==> Signing target-files -> $SIGNED_TARGET_FILES"
(cd "$AOSP_DIR" && sign_target_files_apks "${EXTRA_SIGN_ARGS[@]}" "$TARGET_FILES_IN" "$SIGNED_TARGET_FILES")

echo "==> Verifying mac_permissions.xml signer certificates"
python3 - "$SIGNED_TARGET_FILES" "$KEY_DIR" "$AOSP_DIR/build/make/target/product/security" <<'PYEOF'
import subprocess
import sys
import zipfile

signed_tf, key_dir, dev_dir = sys.argv[1:4]

def der_hex(pem_path: str) -> str:
    return subprocess.check_output(
        ["openssl", "x509", "-in", pem_path, "-outform", "DER"]
    ).hex().lower()

plat_keys = ("platform", "sdk_sandbox", "bluetooth", "media", "networkstack", "nfc")

with zipfile.ZipFile(signed_tf) as zf:
    plat_xml = zf.read("SYSTEM/etc/selinux/plat_mac_permissions.xml").decode().lower()
    vendor_xml = zf.read("VENDOR/etc/selinux/vendor_mac_permissions.xml").decode().lower()

for key in plat_keys:
    rel_hex = der_hex(f"{key_dir}/{key}.x509.pem")
    dev_hex = der_hex(f"{dev_dir}/{key}.x509.pem")
    if rel_hex not in plat_xml:
        raise SystemExit(f"ERROR: release cert for {key} missing from plat_mac_permissions.xml")
    if dev_hex in plat_xml:
        raise SystemExit(f"ERROR: AOSP dev cert for {key} still present in plat_mac_permissions.xml")

rel_plat_hex = der_hex(f"{key_dir}/platform.x509.pem")
dev_plat_hex = der_hex(f"{dev_dir}/platform.x509.pem")
if rel_plat_hex not in vendor_xml:
    raise SystemExit("ERROR: release platform cert missing from vendor_mac_permissions.xml")
if dev_plat_hex in vendor_xml:
    raise SystemExit("ERROR: AOSP dev platform cert still present in vendor_mac_permissions.xml")
print("==> mac_permissions.xml verification PASSED")
PYEOF

echo "==> Generating full OTA -> $OTA_ZIP"
ota_from_target_files -k "$WORK_KEYS/releasekey" "$SIGNED_TARGET_FILES" "$OTA_ZIP"

echo "==> Generating OTA channel metadata"
python3 "$AOSP_DIR/script/generate-metadata" "$OTA_ZIP"

if [[ -n "$PREV_TARGET_FILES" ]]; then
  [[ -f "$PREV_TARGET_FILES" ]] || { echo "ERROR: missing prev target_files: $PREV_TARGET_FILES" >&2; exit 1; }
  PREV_TAG="$(basename "$PREV_TARGET_FILES" .zip | sed -E 's/^sunfish-target_files-//')"
  DELTA_ZIP="$OUT_DIR/sunfish-incremental-${PREV_TAG}-${BUILD_NUMBER}.zip"
  echo "==> Generating incremental delta OTA -> $DELTA_ZIP"
  ota_from_target_files -k "$WORK_KEYS/releasekey" -i "$PREV_TARGET_FILES" "$SIGNED_TARGET_FILES" "$DELTA_ZIP"
fi

echo "==> Generating fastboot image zip -> $IMG_ZIP"
img_from_target_files "$SIGNED_TARGET_FILES" "$IMG_ZIP"

cp -f "$KEY_DIR/avb_pkmd.bin" "$OUT_DIR/avb_pkmd.bin"

echo "==> Packaging factory installer zip -> $FACTORY_ZIP"
FACTORY_ROOT="$WORK_STAGE/sunfish-factory-$BUILD_NUMBER"
mkdir -p "$FACTORY_ROOT"
cp -f "$IMG_ZIP" "$FACTORY_ROOT/image-sunfish-$BUILD_NUMBER.zip"
cp -f "$KEY_DIR/avb_pkmd.bin" "$FACTORY_ROOT/avb_pkmd.bin"
if [[ -n "$S2_FW_DIR" ]]; then
  [[ -f "$S2_FW_DIR/bootloader.img" ]] && cp -f "$S2_FW_DIR/bootloader.img" "$FACTORY_ROOT/bootloader-sunfish-s2.img"
  [[ -f "$S2_FW_DIR/radio.img" ]] && cp -f "$S2_FW_DIR/radio.img" "$FACTORY_ROOT/radio-sunfish-s2.img"
fi

cat > "$FACTORY_ROOT/flash-all.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if ! command -v fastboot >/dev/null; then
  echo "fastboot not found" >&2
  exit 1
fi

PRODUCT="$(fastboot getvar product 2>&1 | awk -F': ' '/product:/ {print $2}' | tr -d '\r')"
if [[ "$PRODUCT" != "sunfish" ]]; then
  echo "Expected product 'sunfish', got '$PRODUCT'" >&2
  exit 1
fi

if [[ -f bootloader-sunfish-s2.img ]]; then
  fastboot flash --slot=other bootloader bootloader-sunfish-s2.img
  fastboot --set-active=other
  fastboot reboot-bootloader
  sleep 5
  fastboot flash --slot=other bootloader bootloader-sunfish-s2.img
  fastboot --set-active=other
  fastboot reboot-bootloader
  sleep 5
fi
if [[ -f radio-sunfish-s2.img ]]; then
  fastboot flash radio radio-sunfish-s2.img
  fastboot reboot-bootloader
  sleep 5
fi

fastboot erase avb_custom_key
fastboot flash avb_custom_key avb_pkmd.bin
fastboot -w --skip-reboot update IMAGE_ZIP_PLACEHOLDER
fastboot reboot-bootloader
EOF
sed -i "s|IMAGE_ZIP_PLACEHOLDER|image-sunfish-$BUILD_NUMBER.zip|g" "$FACTORY_ROOT/flash-all.sh"
chmod +x "$FACTORY_ROOT/flash-all.sh"

(cd "$WORK_STAGE" && rm -f "$FACTORY_ZIP" && zip -r "$FACTORY_ZIP" "sunfish-factory-$BUILD_NUMBER" >/dev/null)

echo "==> Release artifacts complete in $OUT_DIR:"
ls -lh "$OUT_DIR"
