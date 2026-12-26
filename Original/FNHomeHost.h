#pragma once
#import <UIKit/UIKit.h>
// Main-thread only. Pass NO for both modes when the host leaves the window.
void FNUpdateHomeHost(UIView *container,BOOL native,BOOL classic);
void FNHomeSelectionChanged(UIView *container);
NSString *FNHomeStatus(UIView *container);
