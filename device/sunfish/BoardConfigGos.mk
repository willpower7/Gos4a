# GrapheneOS 17 BoardConfig extensions for sunfish

# Prebuilt hardened S2 msm-4.14 kernel & modules
TARGET_PREBUILT_KERNEL := device/google/sunfish-kernel/Image.lz4
BOARD_PREBUILT_DTBOIMAGE := device/google/sunfish-kernel/dtbo.img
BOARD_PREBUILT_DTBIMAGE_DIR := device/google/sunfish-kernel
BOARD_VENDOR_KERNEL_MODULES := $(wildcard device/google/sunfish-kernel/modules/*.ko)
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true

# Partitions
AB_OTA_PARTITIONS += \
    vendor
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4

# Verified Boot (enabled; custom release keys set via AVB_CUSTOM_KEY_PATH / signing)
BOARD_AVB_ENABLE := true

# GrapheneOS sepolicy extensions
BOARD_VENDOR_SEPOLICY_DIRS += device/google/sunfish/sepolicy-gos/vendor

# Compatibility flags for extracted S2 prebuilts
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# Point wpa_supplicant/hostapd (root Soong namespace) at legacy qcwcn lib
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := //hardware/qcom/wlan/legacy:lib_driver_cmd_qcwcn
BOARD_HOSTAPD_PRIVATE_LIB := //hardware/qcom/wlan/legacy:lib_driver_cmd_qcwcn

# Skip vendor/google/sunfish/BoardConfigVendor.mk: it only appends 11 static EOL S2 firmware
# partitions (abl, aop, devcfg, hyp, keymaster, modem, qupfw, tz, uefisecapp, xbl, xbl_config)
# whose Make add-radio-file-sha1-checked rules are ignored by Android 17 Soong android_device.
# S2 bootloader/radio firmware is flashed once via fastboot.
