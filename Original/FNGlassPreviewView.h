#pragma once
#import <UIKit/UIKit.h>
@interface FNGlassPreviewView : UIView
- (instancetype)initWithSelection:(BOOL)selection;
- (void)reloadMaterial;
- (void)refresh;
@end
