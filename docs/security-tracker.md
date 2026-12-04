# Sunfish Security & Vulnerability Tracker

This document tracks security posture, patch sources, and hardware/firmware boundaries for the Pixel 4a (`sunfish`, Qualcomm `sm7150`) GrapheneOS Android 17 port.

## 1. Security Boundary (What Can vs. Cannot Be Patched)

| Layer | Patchable? | Upstream Source / Strategy |
| :--- | :--- | :--- |
| Android OS / Framework / ART / Native libs | Yes | Track `GrapheneOS/platform_manifest` (`17`) monthly ASB & QPR releases |
| System WebView & Browser (`Vanadium`) | Yes | Track upstream GrapheneOS `Vanadium` updates |
| Linux Kernel (`4.14` `msm-4.14`) | Yes | Track `LineageOS/android_kernel_google_msm-4.14` (OpenELA LTS) + Google `S2` Lishen (`8230020501`) battery safety mitigation + backport `sm7150`/KGSL/WLAN/binder CVEs & GrapheneOS kernel hardening |
| Verified Boot & Signing | Yes | Private release keys + `avb_custom_key` + locked bootloader (`user` build) |
| Bootloader (`s5`), Modem/Baseband, DSPs, GPU FW, TEE, Titan M FW | **No** | Closed-source Google/Qualcomm binaries capped at final stock `TQ3A.230805.001.S2` (`2023-09-05` vendor SPL) |
| Hardware CPU Mitigations (MTE, PAC/BTI, Titan M2) | **No** | Physically absent on Snapdragon 730G (ARMv8.2-A) and Titan M |

## 2. Continuous Patching Workflow

1. **Upstream GrapheneOS Sync:** Rebase/update manifest to each new `GrapheneOS/platform_manifest` `17` release tag.
2. **Kernel & Driver CVE Audit:** Pull latest OpenELA `4.14` updates from `LineageOS/android_kernel_google_msm-4.14` (`lineage-24.0`), plus audit Qualcomm security bulletins and Android kernel CVEs affecting `msm-4.14` (binder, KGSL/adreno, qcacld-3.0 Wi-Fi, ion/dma-buf, audio/camera drivers, eBPF).
3. **GrapheneOS Kernel Hardening Checklist (4.14-compatible):**
   - `CONFIG_INIT_ON_ALLOC_DEFAULT_ON` / zeroing allocs
   - `CONFIG_SLAB_FREELIST_HARDENED` & `CONFIG_SLAB_FREELIST_RANDOM`
   - `CONFIG_HARDENED_USERCOPY`
   - `CONFIG_STACKPROTECTOR_STRONG`
   - Yama `ptrace_scope`, `kptr_restrict`, `dmesg_restrict`
   - Restrict unprivileged `userns` / unprivileged BPF where compatible with Android 17 `NetBpfLoad`
4. **Release & OTA:** Build signed `user` release, generate incremental delta from previous `target-files`, and publish to the custom OTA channel.

## 3. Patch Audit Log

| Date | Component | CVE / Advisory / Upstream Tag | Status |
| :--- | :--- | :--- | :--- |
| 2026-12-03 | `msm-4.14` (`sunfish` battery) | `TQ3A.230805.001.S2` Lishen (`8230020501`) safety patches (`36d0213d1`..`c6d66c401`) | Applied on `gos4a-17` |
| 2026-12-03 | `msm-4.14` (hardening) | `kernel/gos4a_hardening.fragment` (`INIT_STACK_ALL_ZERO`, `INIT_ON_ALLOC/FREE`, `SLAB_FREELIST_*`, `UNMAP_KERNEL_AT_EL0`, Yama, `DMESG_RESTRICT`, `BPF_UNPRIV_DEFAULT_OFF`) | Ready for kernel build |
| *Pending* | Baseline Bringup | GrapheneOS `17` + `msm-4.14` (`lineage-24.0` + `gos4a-17`) | Syncing AOSP `17` |
