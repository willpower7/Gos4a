#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="$REPO_ROOT/aosp/device/google/sunfish"
SRC_OVERLAY="$REPO_ROOT/device/sunfish"

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "ERROR: $TARGET_DIR does not exist. Populate it from lineage-device-sunfish first." >&2
  exit 1
fi

# Remove LineageSDK / Lineage-only components
rm -rf \
  "$TARGET_DIR/parts" \
  "$TARGET_DIR/lineage_sunfish.mk" \
  "$TARGET_DIR/device-lineage.mk" \
  "$TARGET_DIR/BoardConfigLineage.mk" \
  "$TARGET_DIR/overlay-lineage" \
  "$TARGET_DIR/sepolicy-lineage"

# Install GrapheneOS 17 adaptation files
rm -f "$TARGET_DIR/Android.mk"
cp -f "$SRC_OVERLAY/sunfish.mk" "$TARGET_DIR/sunfish.mk"
cp -f "$SRC_OVERLAY/AndroidProducts.mk" "$TARGET_DIR/AndroidProducts.mk"
cp -f "$SRC_OVERLAY/BoardConfigGos.mk" "$TARGET_DIR/BoardConfigGos.mk"
cp -f "$SRC_OVERLAY/device-gos.mk" "$TARGET_DIR/device-gos.mk"
cp -f "$SRC_OVERLAY/init.sunfish.grapheneos.rc" "$TARGET_DIR/init.sunfish.grapheneos.rc"
cp -f "$SRC_OVERLAY/gps.conf" "$TARGET_DIR/gps.conf"
cp -f "$SRC_OVERLAY/sepolicy/sunfish-sepolicy.mk" "$TARGET_DIR/sepolicy/sunfish-sepolicy.mk"
cp -f "$SRC_OVERLAY/proprietary-files-gos.txt" "$TARGET_DIR/sunfish/proprietary-files.txt"

rm -rf "$TARGET_DIR/overlay-gos" "$TARGET_DIR/sepolicy-gos" "$TARGET_DIR/firmware_mnt"
cp -r "$SRC_OVERLAY/overlay-gos" "$TARGET_DIR/overlay-gos"
cp -r "$SRC_OVERLAY/sepolicy-gos" "$TARGET_DIR/sepolicy-gos"
cp -r "$SRC_OVERLAY/firmware_mnt" "$TARGET_DIR/firmware_mnt"

# Switch BoardConfig-common.mk from BoardConfigLineage.mk to BoardConfigGos.mk
sed -i 's|include device/google/sunfish/BoardConfigLineage\.mk|include device/google/sunfish/BoardConfigGos.mk|g' \
  "$TARGET_DIR/BoardConfig-common.mk"

# Disable Virtual A/B on sunfish: Android 17 libsnapshot removed legacy dm-snapshot
# and requires dm-user/ublk (unavailable on msm-4.14). sunfish's 9.3 GiB super
# partition (4.6 GiB per-slot group) natively supports standard A/B Dynamic Partitions.
sed -i '/virtual_ab_ota/d' "$TARGET_DIR/device.mk"

# Remove blocked Android.mk mountpoint package (replaced in device-gos.mk)
sed -i '/vendor_firmware_mnt_mountpoint/d' "$TARGET_DIR/device.mk"

# Remove Lineage-only xtra_control_prop sepolicy rules
sed -i '/xtra_control_prop/d' \
  "$TARGET_DIR/sepolicy/vendor/qcom/common/hal_gnss_qti.te" \
  "$TARGET_DIR/sepolicy/vendor/qcom/common/location.te"

echo "setup-device-tree: applied GrapheneOS 17 adaptation to $TARGET_DIR"
