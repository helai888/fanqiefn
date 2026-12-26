#pragma once
#import <UIKit/UIKit.h>

// Attach only to an explicitly identified profile search bar, on the main thread.
@interface FNProfileSearchObserver : NSObject
@property(nonatomic,weak) UIView *bar;
- (void)refresh;
@end
void FNObserveProfileSearch(UIView *bar,BOOL enabled);
