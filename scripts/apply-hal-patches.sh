#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_DIR="$REPO_ROOT/aosp"
PATCH_DIR="$REPO_ROOT/patches/hal"

apply_patch() {
  local rel_repo="$1"
  local patch_file="$PATCH_DIR/$2"
  local target="$AOSP_DIR/$rel_repo"

  if [[ ! -s "$patch_file" ]]; then
    return 0
  fi

  if git -C "$target" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
    echo "apply-hal-patches: $rel_repo already patched"
  else
    git -C "$target" apply "$patch_file"
    echo "apply-hal-patches: patched $rel_repo"
  fi
}

apply_patch "vendor/qcom/opensource/commonsys-intf/display" "vendor_qcom_opensource_commonsys-intf_display.patch"
apply_patch "hardware/qcom/sm8150/display" "hardware_qcom_sm8150_display.patch"
apply_patch "hardware/lineage/compat" "hardware_lineage_compat.patch"
apply_patch "hardware/qcom-caf/common" "hardware_qcom-caf_common.patch"
apply_patch "hardware/qcom/wlan" "hardware_qcom_wlan.patch"
apply_patch "hardware/google/camera" "hardware_google_camera.patch"
apply_patch "vendor/qcom/opensource/data-ipa-cfg-mgr-legacy-um" "vendor_qcom_opensource_data-ipa-cfg-mgr-legacy-um.patch"
apply_patch "packages/modules/Connectivity" "packages_modules_Connectivity.patch"
apply_patch "system/bpf" "system_bpf.patch"
apply_patch "system/sepolicy" "system_sepolicy.patch"
apply_patch "frameworks/base" "frameworks_base.patch"
