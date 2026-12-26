#pragma once
#import <UIKit/UIKit.h>
@interface FNNativeHomeTabBar : UITabBar
@property(nonatomic) BOOL opticsRefreshPending;
- (void)scheduleOpticsRefresh;
- (void)refreshOptics:(id)sender;
@end
