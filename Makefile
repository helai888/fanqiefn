TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME := rootless
INSTALL_TARGET_PROCESSES := Reading

include $(THEOS)/makefiles/common.mk

# This is the replacement entry dylib for the original fanqiefn package.
# layout/ keeps the original core and bundled SettingsIcons assets in the same deb.
TWEAK_NAME := fanqiefn
fanqiefn_FILES := Icons.m
fanqiefn_CFLAGS := -fobjc-arc -fvisibility=hidden -Wno-deprecated-declarations
fanqiefn_FRAMEWORKS := UIKit Foundation QuartzCore ImageIO CoreGraphics PhotosUI UniformTypeIdentifiers

include $(THEOS_MAKE_PATH)/tweak.mk

# prepare-core.py patches the original core's LC_ID_DYLIB string. Re-sign that
# copied core after layout staging because the original code signature covers it.
after-stage::
	@core="$$(find "$(THEOS_STAGING_DIR)" -type f -name fanqie3x.dylib -print -quit)"; \
	if [ -z "$$core" ]; then echo "fanqie3x.dylib missing from layout" >&2; exit 1; fi; \
	"$(THEOS)/bin/ldid" -S "$$core"
