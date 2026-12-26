TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME := rootless
INSTALL_TARGET_PROCESSES := Reading

include $(THEOS)/makefiles/common.mk

# Keep the original signed fanqiefn and its filter intact under layout/.
# This target is the second, independently filtered UI module in the same deb.
TWEAK_NAME := fanqiefnIcons
fanqiefnIcons_FILES := Icons.m
fanqiefnIcons_CFLAGS := -fobjc-arc -fvisibility=hidden -Wno-deprecated-declarations
fanqiefnIcons_FRAMEWORKS := UIKit Foundation CoreFoundation QuartzCore ImageIO CoreGraphics PhotosUI UniformTypeIdentifiers

include $(THEOS_MAKE_PATH)/tweak.mk
