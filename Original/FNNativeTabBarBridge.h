#pragma once
#import <UIKit/UIKit.h>
// Reconstructed adapter contract, not a declaration of private host selectors.
@protocol FNTabHost <NSObject>
- (UIView *)fnContainer;
- (NSArray<UIView *> *)fnButtons;
- (NSArray<UIView *> *)fnBackdrops;
- (NSInteger)fnSelectedType;
- (void)fnSelectType:(NSInteger)type;
@end
@class SSTabBarController;
@interface FNNativeTabBarBridge : NSObject <UITabBarDelegate>
@property(nonatomic,weak) SSTabBarController<FNTabHost> *controller;
@property(nonatomic,strong) UITabBar *nativeBar;
@property(nonatomic,copy) NSArray<NSNumber *> *types;
@property(nonatomic,strong) NSMapTable *originalOpacities,*originalBackdropVisibility;
@property(nonatomic,strong) UIColor *originalBackground;
@property(nonatomic) NSInteger hostSelection;
- (void)syncSelection;
- (void)restoreHost:(UIView *)host;
- (void)refresh;
@end
