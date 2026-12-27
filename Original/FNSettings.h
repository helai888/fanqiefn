#pragma once
#import <UIKit/UIKit.h>
#import "ConfigRules.h"
#import "NavigationChoices.h"
// Main thread only. The host owns placement of the entry in its settings list.
UIViewController *FNMakeSettings(void);
UIButton *FNSettingsEntry(UIViewController *host);
FNValues FNReadSettings(void);
// Host-facing values. With the master switch off, all tabs are visible and
// the app chooses the launch page. Stored choices remain intact.
FNNavigationSettings FNReadNavigationSettings(void);
extern NSString *const FNNavigationSettingsDidChange;

// Main thread only. One slot per current viewController, in the same order.
// Slots 0…4 refer to the settings order; -1 leaves an item unmanaged.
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
