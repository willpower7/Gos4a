#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/scripts/env.sh"

KSRC="$REPO_ROOT/kernel-build/msm-4.14"
KOUT="$REPO_ROOT/kernel-build/out-sunfish"
PREBUILT_OUT="$REPO_ROOT/aosp/device/google/sunfish-kernel"
HARDENING_FRAG="$REPO_ROOT/kernel/gos4a_hardening.fragment"

CLANG_BIN="$REPO_ROOT/aosp/prebuilts/clang/host/linux-x86/clang-r547379/bin"
LIBUFDT_BIN="$REPO_ROOT/aosp/prebuilts/misc/linux-x86/libufdt"
DTC_BIN="$REPO_ROOT/aosp/prebuilts/misc/linux-x86/dtc"
BUILD_TOOLS_BIN="$REPO_ROOT/aosp/prebuilts/build-tools/linux-x86/bin"

export PATH="$CLANG_BIN:$LIBUFDT_BIN:$DTC_BIN:$BUILD_TOOLS_BIN:$PATH"
export LD_LIBRARY_PATH="$REPO_ROOT/aosp/prebuilts/clang/host/linux-x86/clang-r547379/lib:${LD_LIBRARY_PATH:-}"
export DTC_EXT="$DTC_BIN/dtc"

JOBS="${JOBS:-$(nproc)}"

MAKE_ARGS=(
  -C "$KSRC"
  O="$KOUT"
  ARCH=arm64
  LLVM=1
  LLVM_IAS=1
  CROSS_COMPILE=aarch64-linux-gnu-
  HOSTCC=clang
  HOSTCXX=clang++
)

mkdir -p "$KOUT" "$PREBUILT_OUT"

for patch in "$REPO_ROOT/kernel/patches/grapheneos"/*.patch; do
  [[ -e "$patch" ]] || continue
  if git -C "$KSRC" apply --reverse --check "$patch" >/dev/null 2>&1; then
    echo "==> Kernel patch already applied: $(basename "$patch")"
  else
    git -C "$KSRC" apply "$patch"
    echo "==> Applied kernel patch: $(basename "$patch")"
  fi
done

echo "==> Generating sunfish_defconfig"
make "${MAKE_ARGS[@]}" sunfish_defconfig

echo "==> Merging Gos4a hardening fragment"
"$KSRC/scripts/kconfig/merge_config.sh" -m -O "$KOUT" "$KOUT/.config" "$HARDENING_FRAG"
make "${MAKE_ARGS[@]}" olddefconfig

echo "==> Building Image.lz4, dtbs, dtbo.img, modules (-j$JOBS)"
make "${MAKE_ARGS[@]}" -j"$JOBS" Image.lz4 dtbs dtbo.img modules

echo "==> Copying artifacts to $PREBUILT_OUT"
cp -f "$KOUT/arch/arm64/boot/Image.lz4" "$PREBUILT_OUT/Image.lz4"
cp -f "$KOUT/arch/arm64/boot/dtbo.img" "$PREBUILT_OUT/dtbo.img"
cp -f "$KOUT/arch/arm64/boot/dts/google/qcom-base/sdmmagpie.dtb" "$PREBUILT_OUT/sdmmagpie.dtb"

rm -rf "$KOUT/modules_staging" "$PREBUILT_OUT/modules"
mkdir -p "$KOUT/modules_staging" "$PREBUILT_OUT/modules"
make "${MAKE_ARGS[@]}" INSTALL_MOD_STRIP=1 INSTALL_MOD_PATH="$KOUT/modules_staging" modules_install
find "$KOUT/modules_staging" -name '*.ko' -exec cp -f {} "$PREBUILT_OUT/modules/" \;

echo "==> Installing kernel UAPI headers to $PREBUILT_OUT/kernel-headers"
rm -rf "$PREBUILT_OUT/kernel-headers"
make "${MAKE_ARGS[@]}" INSTALL_HDR_PATH="$PREBUILT_OUT/kernel-headers" headers_install
if [[ -d "$KSRC/techpack/audio/include/uapi" ]]; then
  cp -r --update=none "$KSRC/techpack/audio/include/uapi/"* "$PREBUILT_OUT/kernel-headers/include/"
fi
find "$PREBUILT_OUT/kernel-headers" \( -name '..install.cmd' -o -name '.install' -o -name 'Android.mk' -o -name 'Android.bp' \) -delete
rm -rf \
  "$PREBUILT_OUT/kernel-headers/include/asm" \
  "$PREBUILT_OUT/kernel-headers/include/asm-generic"
# Remove generic UAPI headers already provided by bionic (except QCOM-extended ones)
BIONIC_UAPI="$REPO_ROOT/aosp/bionic/libc/kernel/uapi"
KH_INC="$PREBUILT_OUT/kernel-headers/include"
while IFS= read -r -d '' hdr; do
  rel="${hdr#"$KH_INC/"}"
  case "$rel" in
    drm/drm_fourcc.h|drm/msm_drm.h|linux/v4l2-controls.h|linux/videodev2.h) continue ;;
  esac
  if [[ -e "$BIONIC_UAPI/$rel" ]]; then
    rm -f "$hdr"
  fi
done < <(find "$KH_INC" -type f -name '*.h' -print0)
sed -i 's|#include "drm\.h"|#include <drm/drm.h>|g' "$KH_INC"/drm/*.h

cat > "$PREBUILT_OUT/Android.bp" <<'EOF'
cc_library_headers {
    name: "generated_kernel_headers",
    vendor_available: true,
    recovery_available: true,
    product_available: true,
    export_include_dirs: ["kernel-headers/include"],
}

cc_defaults {
    name: "generated_kernel_header_defaults",
    vendor_available: true,
    recovery_available: true,
    product_available: true,
    header_libs: ["generated_kernel_headers"],
    export_header_lib_headers: ["generated_kernel_headers"],
}
EOF

echo "==> Kernel build complete:"
ls -lh "$PREBUILT_OUT/Image.lz4" "$PREBUILT_OUT/dtbo.img" "$PREBUILT_OUT/sdmmagpie.dtb"
ls -la "$PREBUILT_OUT/modules/"
