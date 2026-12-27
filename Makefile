TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME := rootless
include $(THEOS)/makefiles/common.mk
TWEAK_NAME := fanqiefn
fanqiefn_FILES := Original/FNBookExportOperation.m Original/FNBookExportRowHelper.m Original/FNExportSink.m Original/FNStoredZIP.m Original/FNChapterParagraphParser.m Original/FNBackdropActionDelegate.m Original/FNLegacyGlassView.m Original/FNLegacyLensGestureHandler.m Original/FNNativeHomeTabBar.m Original/FNNativeTabBarBridge.m Original/FNWeakPlaybackOwner.m Original/FNConfigFileOperation.m Original/FNWechatRewardSaver.m Original/FNGlassSettingsCard.m Original/FNGlassPreviewView.m Original/FNProfileSearchObserver.m Original/FNBookEndFooter.m
fanqiefn_CFLAGS := -fobjc-arc -fblocks -fvisibility=hidden -Wno-deprecated-declarations
fanqiefn_FRAMEWORKS := UIKit Foundation CoreFoundation QuartzCore CoreGraphics UniformTypeIdentifiers
include $(THEOS_MAKE_PATH)/tweak.mk
