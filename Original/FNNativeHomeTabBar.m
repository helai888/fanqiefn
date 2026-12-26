#import "FNNativeHomeTabBar.h"
#import "NativeRules.h"
@implementation FNNativeHomeTabBar
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if(self.window)[self scheduleOpticsRefresh];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [self scheduleOpticsRefresh];
}
- (void)scheduleOpticsRefresh {
    if(!fnCanQueue(self.window!=nil,self.opticsRefreshPending))return;
    self.opticsRefreshPending=YES;
    __weak FNNativeHomeTabBar *weakBar=self;
    __weak UIWindow *origin=self.window;
    dispatch_async(dispatch_get_main_queue(),^{
        FNNativeHomeTabBar *bar=weakBar;
        if(!bar)return;
        bar.opticsRefreshPending=NO;
        if(fnCanApply(bar.window!=nil,bar.window==origin))[bar refreshOptics:nil];
        else if(bar.window)[bar scheduleOpticsRefresh];
    });
}
- (void)refreshOptics:(id)sender {
    // Provisional font source. Preserve non-font title attributes.
    UIFont *font=[UIFont preferredFontForTextStyle:UIFontTextStyleCaption2 compatibleWithTraitCollection:self.traitCollection];
    UIControlState states[]={UIControlStateNormal,UIControlStateSelected};
    BOOL changed=NO;
    for(UITabBarItem *item in self.items)for(int i=0;i<2;i++){
        NSDictionary *old=[item titleTextAttributesForState:states[i]];
        if([font isEqual:old[NSFontAttributeName]])continue;
        NSMutableDictionary *attributes=[old mutableCopy]?:[NSMutableDictionary dictionary];
        attributes[NSFontAttributeName]=font;
        [item setTitleTextAttributes:attributes forState:states[i]];
        changed=YES;
    }
    if(changed)[self setNeedsLayout];
}
@end
