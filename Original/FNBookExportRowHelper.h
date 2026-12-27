#pragma once
#import <UIKit/UIKit.h>
@class NSMapTable, UITableViewCell, UIButton;
@interface FNBookExportRowHelper : NSObject
@property(nonatomic, weak) UITableViewCell *cell;
@property(nonatomic, strong) UIButton *button;
@property(nonatomic, strong) NSMapTable *labelFrames;
- (void)restoreLabels;
- (void)tap;
@end
