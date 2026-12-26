#pragma once
#import <UIKit/UIKit.h>
@interface FNBookEndFooter : NSObject
@property(nonatomic) CGFloat padding;
@property(nonatomic,strong) UIView *spacerView;
- (UIView *)view;
- (CGSize)calculateViewSizeWithMaxWidth:(CGFloat)width;
- (NSNumber *)topMargin;
- (NSNumber *)bottomMargin;
- (BOOL)needTopLine;
- (BOOL)needBottomLine;
- (NSNumber *)topLineHeight;
- (NSNumber *)topLineMargin;
- (UIColor *)topLineColor;
@end
