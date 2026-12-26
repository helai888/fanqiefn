#pragma once
#import <UIKit/UIKit.h>
#import "../IconState.h"
// Opt-in renderer: publish the host-confirmed type, never a proposed gesture index.
@protocol FNIconHost <NSObject>
- (NSInteger)fnSelectedType;
- (void)fnApplySelectedIconID:(NSString *)key;
@end
static inline void fnPublishIcon(id host){
    if([host conformsToProtocol:@protocol(FNIconHost)]){
        id<FNIconHost> renderer=host;
        [renderer fnApplySelectedIconID:fgTypeKey([renderer fnSelectedType])];
    }
}
// Main queue only. A new observation supersedes prior work for this bar.
void FNRenderIcons(UIView *bar);
void FNObserveSelection(UIView *bar,void (^readCurrent)(void));
void FNEndObservation(UIView *bar);
