#pragma once
#import <UIKit/UIKit.h>
@interface FNLegacyGlassView : UIView
@property(nonatomic,readonly) UIView *contentView;
- (void)updateWithCornerRadius:(CGFloat)radius;
@end
