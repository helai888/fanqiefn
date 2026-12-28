#pragma once
#import <UIKit/UIKit.h>
#import "ConfigRules.h"
#import "NavigationChoices.h"
// Main thread only. The host owns placement of the entry in its settings list.
UIViewController *FNMakeSettings(void);
UIButton *FNSettingsEntry(UIViewController *host);
FNValues FNReadSettings(void);
// Saved display mode, also available to previews while glass is disabled.
FNGlassMode FNReadGlassMode(void);
// Optional integration. The host owns a transparent tab bar and places this
// noninteractive background behind it. Refresh on FNFloatingStyleDidChange.
extern NSString *const FNFloatingStyleDidChange;
UIView *FNMakeFloatingBackground(void);
void FNRefreshFloatingBackground(UIView *background);
// Forward user selections only, from the host's own delegate.
void FNTabSelectionFeedback(UITabBarController *host);
// Host-facing values. With the master switch off, all tabs are visible and
// the app chooses the launch page. Stored choices remain intact.
FNNavigationSettings FNReadNavigationSettings(void);
extern NSString *const FNNavigationSettingsDidChange;

// Main thread only. One slot per current viewController, in the same order.
// Slots 0…4 refer to the settings order; -1 leaves an item's visibility and images unmanaged.
// While glass is enabled, named slots follow the saved text/icon display mode.
// Turning glass off or unbinding restores the titles and images still owned by this binding.
// Unbind before the host rebuilds its tab list, then bind again with a fresh map.
BOOL FNBindBottomTabs(UITabBarController *host,NSArray<NSNumber *> *slots);
void FNUnbindBottomTabs(UITabBarController *host);
// Non-owning bindings for host-supplied controls on the main thread.
// Hidden keys must be known hide.* entries; top slots are 0…4 in settings order.
// Binding owns view.hidden until unbound and preserves the initial hidden value.
// Unbind before the host changes that value or reuses the control.
BOOL FNBindHiddenItem(UIView *view,NSString *key);
BOOL FNBindTopItem(UIView *view,NSInteger slot);
void FNUnbindItem(UIView *view);
// Call once per cold launch after binding tabs, not on preference edits/resume.
// Returns NO for follow-app, absent targets, or a changed/unbound tab list.
BOOL FNApplyLaunchChoice(UITabBarController *host);
