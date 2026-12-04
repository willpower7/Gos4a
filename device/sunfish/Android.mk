LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),sunfish)
include $(call all-subdir-makefiles,$(LOCAL_PATH))

include $(CLEAR_VARS)
LOCAL_MODULE := vendor_firmware_mnt_mountpoint
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)
LOCAL_POST_INSTALL_CMD := mkdir -p $(TARGET_OUT_VENDOR)/firmware_mnt
include $(BUILD_PHONY_PACKAGE)
endif
