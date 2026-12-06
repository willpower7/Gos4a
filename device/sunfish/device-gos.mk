# GrapheneOS 17 hardware/HAL adaptation for sunfish (clean LineageOS 24.0 HAL hooks without LineageSDK/bloat)

DEVICE_PACKAGE_OVERLAYS += device/google/sunfish/overlay-gos

PRODUCT_SOONG_NAMESPACES += \
    vendor/qcom/opensource/commonsys-intf/display \
    vendor/qcom/opensource/display

$(call inherit-product, hardware/qcom-caf/common/common.mk)

# DebugFS & VINTF kernel check
PRODUCT_SET_DEBUGFS_RESTRICTIONS := true
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# CHRE
$(call soong_config_set,chre,chre_daemon_dsp_library,//vendor/google/sunfish:libadsprpc)
$(call soong_config_set_bool,chre,chre_daemon_load_into_sensorspd,true)
PRODUCT_PACKAGES += \
    chre_daemon_msm

# Display
$(call soong_config_set,qtidisplay,drmpp,true)
$(call soong_config_set,qtidisplay,gralloc4,true)
$(call soong_config_set,qtidisplay,gralloc_handle_has_reserved_size,true)

# GPS & Identity credential
PRODUCT_PACKAGES += \
    flp.conf \
    android.hardware.identity_credential.xml

# ION
$(call soong_config_set_bool,libion,legacy_impl,true)

# Wi-Fi
PRODUCT_PACKAGES += \
    libwifi-hal-ctrl:64

# Vendor mountpoint for modem partition (via Soong install_symlink to avoid fsgen firmware* prefix bug)
PRODUCT_PACKAGES += \
    vendor_firmware_mnt_mountpoint

# Qualcomm IMS shared library needed by org.codeaurora.ims
PRODUCT_PACKAGES += \
    ims-ext-common \
    ims_ext_common.xml

# First-stage filesystem check for /metadata (previously pulled in by Virtual A/B)
PRODUCT_PACKAGES += \
    e2fsck_ramdisk

# Vendor properties
TARGET_VENDOR_PROP := device/google/sunfish/vendor.prop
