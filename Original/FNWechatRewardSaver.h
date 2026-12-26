#pragma once
#import <UIKit/UIKit.h>

// The caller retains one receiver per explicit save request until completion.
@interface FNWechatRewardSaver : NSObject
@property(nonatomic,weak) UIViewController *presenter;
- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error contextInfo:(void *)context;
@end
