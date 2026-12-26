TARGET := iphone:clang:latest:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME := rootless
include $(THEOS)/makefiles/common.mk
TWEAK_NAME := fanqiefn
fanqiefn_FILES := Icons.m Original/FNBackdropActionDelegate.m Original/FNBookEndFooter.m Original/FNGlassPreviewView.m Original/FNGlassSettingsCard.m Original/FNHomeHost.m Original/FNIconConfirmation.m Original/FNLegacyGlassView.m Original/FNLegacyLensGestureHandler.m Original/FNNativeHomeTabBar.m Original/FNNativeTabBarBridge.m Original/FNProfileSearchObserver.m Original/FNWeakPlaybackOwner.m Original/FNWechatRewardSaver.m
fanqiefn_CFLAGS := -DFN_SOURCE_TARGET=1 -fobjc-arc -fblocks -fvisibility=hidden -Wno-deprecated-declarations
fanqiefn_FRAMEWORKS := UIKit Foundation CoreFoundation QuartzCore ImageIO CoreGraphics PhotosUI UniformTypeIdentifiers
include $(THEOS_MAKE_PATH)/tweak.mk
