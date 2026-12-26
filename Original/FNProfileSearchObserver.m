#import "FNProfileSearchObserver.h"
#import <objc/runtime.h>

static char observerKey;
@implementation FNProfileSearchObserver
- (instancetype)init {
    self=[super init];
    if(self){
        NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(environmentChanged:)
                       name:UIApplicationDidBecomeActiveNotification object:nil];
        [center addObserver:self selector:@selector(environmentChanged:)
                       name:UIContentSizeCategoryDidChangeNotification object:nil];
    }
    return self;
}
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}
- (void)environmentChanged:(NSNotification *)notification {
    __weak FNProfileSearchObserver *owner=self;
    dispatch_async(dispatch_get_main_queue(),^{[owner refresh];});
}
- (void)refresh {
    UIView *view=self.bar;
    if(view.window && !view.hidden)[view setNeedsLayout];
}
@end

void FNObserveProfileSearch(UIView *bar,BOOL enabled){
    if(!bar)return;
    FNProfileSearchObserver *observer=objc_getAssociatedObject(bar,&observerKey);
    if(!enabled){
        observer.bar=nil;
        objc_setAssociatedObject(bar,&observerKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if(!observer){
        observer=[FNProfileSearchObserver new];
        observer.bar=bar;
        objc_setAssociatedObject(bar,&observerKey,observer,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [observer refresh];
}
