# GrapheneOS Android 17 product definition for Google Pixel 4a (sunfish)

# System
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/generic_system.mk)

PRODUCT_ENFORCE_ARTIFACT_PATH_REQUIREMENTS := relaxed

# SystemExt
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_system_ext.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony_system_ext.mk)

# Product
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_product.mk)

# Vendor
TARGET_SUPPORTS_OMX_SERVICE := false
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_vendor.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony_vendor.mk)

# Device & extracted S2 blobs
$(call inherit-product, device/google/sunfish/device-sunfish.mk)
$(call inherit-product, device/google/sunfish/device-gos.mk)
$(call inherit-product-if-exists, vendor/google/sunfish/sunfish-vendor.mk)

# GrapheneOS 17 Pixel parity integration
$(call soong_config_set,bootanimation_zip,canvas_size,1080)

PRODUCT_PACKAGES += \
    CarrierConfig2 \
    GosTelephonyProviderOverlay \
    GosTelephonyOverlay \
    restrict-pixel-health-association \
    TrichromeWebViewDualArch \
    TrichromeChromeDualArch

PRODUCT_PRODUCT_PROPERTIES += \
    persist.vendor.intelligence=off

PRODUCT_COPY_FILES += \
    vendor/adevtool/config/mk/google_devices/common/init.pixel.grapheneos.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.pixel.grapheneos.rc \
    device/google/sunfish/init.sunfish.grapheneos.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.sunfish.grapheneos.rc \
    device/google/sunfish-kernel/Image.lz4:kernel

BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
VENDOR_SECURITY_PATCH := 2023-09-05

PRODUCT_MANUFACTURER := Google
PRODUCT_BRAND := google
PRODUCT_NAME := sunfish
PRODUCT_DEVICE := sunfish
PRODUCT_MODEL := Pixel 4a
