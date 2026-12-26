#pragma once
#import <UIKit/UIKit.h>
// Adapter supplies views in visual order. Selection returns the actual button.
@protocol FNLensHost <NSObject>
- (UIView *)fnLensPlate;
- (NSArray<UIView *> *)fnLensButtons;
- (UILabel *)fnLensTitle:(UIView *)button;
- (void)fnLensSelect:(UIView *)button;
@optional
- (UIView *)fnLensContainer;
@end
@class SSTabBar;
@interface FNLegacyLensGestureHandler : NSObject <UIGestureRecognizerDelegate>
@property(nonatomic,weak) SSTabBar<FNLensHost> *bar;
@property(nonatomic,strong) UIView *tintOverlay;
@property(nonatomic,strong) CAShapeLayer *tintMask;
@property(nonatomic,strong) NSMutableArray *tintSources,*originalTitleMasks,*titleCutoutMasks;
@property(nonatomic,strong) CADisplayLink *tintDisplayLink;
@property(nonatomic) double tintDeadline;
- (void)cancelLensTint;
- (void)stopLensTint;
- (void)beginLensTint;
- (void)updateLensTint;
- (NSInteger)visibleButtonCount;
- (CGRect)slotFrameAtIndex:(NSInteger)i count:(NSInteger)n plate:(UIView *)plate;
- (void)selectTabAtIndex:(NSInteger)i;
- (void)handlePan:(UIPanGestureRecognizer *)pan;
@end
