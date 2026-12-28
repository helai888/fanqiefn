#pragma once
#import <UIKit/UIKit.h>
#import "ConfigRules.h"
@interface FNGlassPreviewView : UIView
- (instancetype)initWithSelection:(BOOL)selection;
- (void)reloadMaterial;
- (void)refresh;
@end
// Draft values live only as long as the preview, never in the preferences store.
void FNPreviewSetDraft(FNGlassPreviewView *view,BOOL material,int value);
int FNPreviewGetDraft(FNGlassPreviewView *view,BOOL material);
void FNPreviewSetMode(FNGlassPreviewView *view,FNGlassMode mode);
// Defaults 22/11 pt. Clamp icon to 16–30 and text to 9–15.
void FNPreviewSetSizes(FNGlassPreviewView *view,int icon,int text);
