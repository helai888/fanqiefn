#pragma once
#import <UIKit/UIKit.h>
// Main-thread only. Call with enabled=NO when the host leaves the window.
void FNUpdateHomeHost(UIView *container,BOOL native,BOOL classic);
void FNHomeSelectionChanged(UIView *container);
