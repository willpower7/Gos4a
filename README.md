# Gos4a — GrapheneOS Android 17 Port for Pixel 4a (`sunfish`)

Porting and maintaining GrapheneOS (Android 17 / `17` branch) for the Google Pixel 4a (`sunfish`), targeting production-grade security parity with supported GrapheneOS devices:

- **Production `user` builds** with SELinux enforcing, `hardened_malloc`, Vanadium browser/WebView, Sandboxed Google Play (`GmsCompat`), Network/Sensors/Storage/Contact Scopes, Secure USB-C, Auto-reboot, Duress PIN, and Private Space.
- **Verified Boot & Locked Bootloader** using self-generated release keys and `avb_custom_key`.
- **Live Seamless A/B OTA Updates** via GrapheneOS `Updater` (`OFFICIAL_BUILD=true`) pointed at a self-hosted static HTTPS update server, including incremental delta OTAs.
- **Continuous Vulnerability Patching** tracking upstream GrapheneOS `17` releases alongside Linux `4.14` (`msm-4.14` / OpenELA) and `sm7150` security backports (see [security-tracker.md](docs/security-tracker.md)).

## Repository Layout

- `manifests/` — Local repo manifests overlaying `GrapheneOS/platform_manifest` (`17`)
- `device/` — `sunfish` device configuration and GrapheneOS integration overlays
- `kernel/` — Kernel defconfig fragments, hardening patches, and build scripts for `msm-4.14`
- `patches/` — Out-of-tree platform patches (if needed beyond manifest overlays)
- `scripts/` — Environment setup, privacy/secret pre-commit checks, build & release automation
- `docs/` — Architecture notes and vulnerability tracking

> Large source trees (`aosp/`, `kernel-build/`), factory downloads (`downloads/`), extracted proprietary blobs (`vendor-blobs/`), signing keys (`keys/`), and release artifacts (`releases/`) are strictly gitignored and never pushed.

## Privacy & Key Hygiene

Run `./scripts/check-privacy.sh` (also installed as `.git/hooks/pre-commit`) before committing to ensure no signing keys, local paths, or device identifiers enter version control.
