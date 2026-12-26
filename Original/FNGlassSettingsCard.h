#pragma once
#import <UIKit/UIKit.h>
// Reconstruction marker only: the original 48-point subtype is still unknown.
@protocol FNCardTallControl <NSObject>
@end
@interface FNGlassSettingsCard : UIView
- (instancetype)initWithControls:(NSArray<UIView *> *)controls;
- (CGFloat)arrangeWidth:(CGFloat)width apply:(BOOL)apply;
@end
