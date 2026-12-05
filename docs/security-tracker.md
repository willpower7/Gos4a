# Sunfish Security & Vulnerability Tracker

This document tracks security posture, patch sources, kernel hardening verification, and hardware/firmware boundaries for the Pixel 4a (`sunfish`, Qualcomm `sm7150`) GrapheneOS Android 17 port.

## 1. Security Boundary (What Can vs. Cannot Be Patched)

| Layer | Patchable? | Upstream Source / Strategy |
| :--- | :--- | :--- |
| Android OS / Framework / ART / Native libs | Yes | Track `GrapheneOS/platform_manifest` (`17`) monthly ASB & QPR releases |
| System WebView & Browser (`Vanadium`) | Yes | Track upstream GrapheneOS `Vanadium` updates |
| Linux Kernel (`4.14` `msm-4.14`) | Yes | OpenELA `4.14.357` (`LineageOS/android_kernel_google_msm-4.14`) + Google `S2` Lishen (`8230020501`) 3.95V battery safety commits + backported `5.10` eBPF + GrapheneOS kernel hardening (`kernel/gos4a_hardening.fragment`) |
| Verified Boot & Signing | Yes | Private 4096-bit release keys + `avb_custom_key` + locked bootloader (`user` build, `SHA256_RSA4096`) |
| Bootloader (`s5-0.5-10252351`), Modem/Baseband (`g7150-00112-230505-B-10075601`), DSPs, GPU FW, TEE, Titan M FW | **No** | Closed-source Google/Qualcomm binaries capped at final stock `TQ3A.230805.001.S2` (`2023-09-05` vendor SPL) |
| Hardware CPU Mitigations (MTE, PAC/BTI, Titan M2) | **No** | Physically absent on Snapdragon 730G (ARMv8.2-A) and Titan M |

## 2. Automated Verification (`scripts/cve-audit.sh`)

Run `./scripts/cve-audit.sh` after any kernel or DTBO rebuild. It verifies:
- Kernel base `4.14.357-openela` (`msm-4.14`).
- All 8 Google `TQ3A.230805.001.S2` Lishen (`8230020501`) battery safety commits on `gos4a-17` AND compiled `dtbo.img` enforcing `qcom,max-voltage-uv = <0x3c45b0>` (`3950000` uV) across all DTBO overlays.
- Active hardening Kconfig options (`CONFIG_INIT_STACK_ALL_ZERO=y`, `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y`, `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`, `CONFIG_SLAB_FREELIST_HARDENED=y`, `CONFIG_SLAB_FREELIST_RANDOM=y`, `CONFIG_HARDENED_USERCOPY=y`, `CONFIG_CC_STACKPROTECTOR_STRONG=y`, `CONFIG_UNMAP_KERNEL_AT_EL0=y`, `CONFIG_ARM64_SW_TTBR0_PAN=y`, `CONFIG_STRICT_KERNEL_RWX=y`, `CONFIG_STRICT_MODULE_RWX=y`, `CONFIG_RANDOMIZE_BASE=y`, `CONFIG_DEBUG_LIST=y`, `CONFIG_SECURITY_YAMA=y`, `CONFIG_SECURITY_DMESG_RESTRICT=y`, `CONFIG_BPF_UNPRIV_DEFAULT_OFF=y`, `CONFIG_CFI_CLANG=y`, `CONFIG_SHADOW_CALL_STACK=y`, `CONFIG_LTO_CLANG=y`, `CONFIG_UBSAN_TRAP=y`, `# CONFIG_USER_NS is not set`, `# CONFIG_NF_TABLES is not set`).

## 3. Continuous Patching Workflow

1. **Upstream GrapheneOS Sync:** Rebase/update manifest to each new `GrapheneOS/platform_manifest` `17` release tag and run `./scripts/apply-hal-patches.sh`.
2. **Kernel & Driver CVE Audit:** Track `LineageOS/android_kernel_google_msm-4.14` (`lineage-24.0`), plus audit Qualcomm security bulletins and Android kernel CVEs affecting `msm-4.14` (binder, KGSL/adreno, qcacld-3.0 Wi-Fi, ion/dma-buf, f2fs, eBPF).
3. **Release & OTA:** Build signed `user` release with `./scripts/release-sunfish.sh`, generate incremental delta via `--prev-target-files`, and stage for Tailscale HTTPS OTA with `./scripts/publish-ota.sh`.

## 4. Patch & Bringup Audit Log

| Date | Component | CVE / Advisory / Milestone | Status |
| :--- | :--- | :--- | :--- |
| 2026-12-03 | `msm-4.14` (`sunfish` battery) | `TQ3A.230805.001.S2` Lishen (`8230020501`) 3.95V safety patches (`50a243e6c`..`ef4f6cb19`) | Verified live (`fv_uv=3950000`) & in `dtbo.img` |
| 2026-12-04 | `msm-4.14` (hardening) | `kernel/gos4a_hardening.fragment` (zero-init, SLAB freelist hardening, CFI/SCS/LTO/UBSAN_TRAP, Yama, `DMESG_RESTRICT`, `BPF_UNPRIV_DEFAULT_OFF`, `USER_NS=n`, `NF_TABLES=n`) | Verified in `out-sunfish/.config` |
| 2026-12-05 | `nf_tables` (`CVE-2024-1086`, `CVE-2023-32233`) | `CONFIG_NF_TABLES` disabled in kernel config | Mitigated (attack surface absent) |
| 2026-12-05 | `drivers/android/binder.c` | `CVE-2023-20938` (`is_failure` buffer release guard) & FDA `SIZE_MAX / sizeof(u32)` overflow check | Verified present in `4.14.357` |
| 2026-12-05 | `kernel/bpf/` | `CONFIG_BPF_UNPRIV_DEFAULT_OFF=y`, `sanitize_val_alu()`, backported `5.10` eBPF (`ringbuf`, `devmap_hash`, `cgroup getsockopt`, `mmap`) | Verified present in `4.14.357` |
| 2026-12-05 | `drivers/gpu/msm/kgsl.c` & `qcacld-3.0` | `gpumem_alloc_entry` size bounds present; proprietary `sm7150` KGSL/WLAN driver ASB fixes | Baseline verified; ongoing ASB tracking required |
| 2026-12-05 | Android 17 + `4.14` userspace bringup | Lineage `libion`/`libdmabufheap`/`chre`, `/dev/ion` SELinux label, `ro.bpf.kver_override` support in `KernelUtils.h` + `bpfloader.rs` + `property_contexts` | Patched; rebuilt for morning hardware validation |
