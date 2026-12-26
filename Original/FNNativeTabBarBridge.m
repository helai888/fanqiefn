#import "FNIconHost.h"
#import "FNNativeTabBarBridge.h"
#import "NativeRules.h"
#import "ConfirmRules.h"
// types follows the order of the supplied native items, not the host view order.
static NSInteger indexFor(FNNativeTabBarBridge *bridge,NSInteger type){
    NSArray *types=bridge.types;
    if(!types.count || types.count>10 || types.count!=bridge.nativeBar.items.count)return -1;
    long ids[10];
    for(NSUInteger i=0;i<types.count;i++)ids[i]=[types[i] integerValue];
    return fnNativeIndex(ids,types.count,type);
}
static id<FNTabHost> adapter(FNNativeTabBarBridge *bridge){
    id host=bridge.controller;
    return [host conformsToProtocol:@protocol(FNTabHost)]?host:nil;
}
static void restoreAppearance(FNNativeTabBarBridge *bridge,UIView *host){
    for(UIView *v in bridge.originalOpacities.keyEnumerator.allObjects)
        v.layer.opacity=[[bridge.originalOpacities objectForKey:v] floatValue];
    for(UIView *v in bridge.originalBackdropVisibility.keyEnumerator.allObjects)
        v.hidden=[[bridge.originalBackdropVisibility objectForKey:v] boolValue];
    host.backgroundColor=bridge.originalBackground;
}
@implementation FNNativeTabBarBridge
- (void)syncSelection {
    id<FNTabHost> host=adapter(self);
    if(!host)return;
    NSInteger type=[host fnSelectedType];
    NSInteger i=indexFor(self,type);
    if(i<0)return;
    self.hostSelection=type;
    UITabBarItem *item=self.nativeBar.items[i];
    if(self.nativeBar.selectedItem!=item)self.nativeBar.selectedItem=item;
    FNRenderIcons(self.nativeBar);
    fnPublishIcon(host);
}
- (void)tabBar:(UITabBar *)bar didSelectItem:(UITabBarItem *)item {
    id<FNTabHost> host=adapter(self);
    if(!host || bar!=self.nativeBar)return;
    NSUInteger i=[bar.items indexOfObjectIdenticalTo:item];
    if(i>=self.types.count)return;
    NSInteger type=[self.types[i] integerValue];
    if(indexFor(self,type)!=(NSInteger)i)return;
    __weak FNNativeTabBarBridge *weakBridge=self;
    __weak UITabBar *weakBar=bar;
    __weak id originalHost=host;
    FNObserveSelection(bar,^{
        FNNativeTabBarBridge *bridge=weakBridge;
        if(!bridge || bridge.nativeBar!=weakBar || !originalHost || adapter(bridge)!=originalHost)return;
        NSInteger actual=[adapter(bridge) fnSelectedType];
        NSInteger selected=indexFor(bridge,actual);
        BOOL matches=selected>=0 && bridge.nativeBar.selectedItem==bridge.nativeBar.items[selected];
        if(fnNeedsSync(selected,actual,bridge.hostSelection,matches))
            [bridge syncSelection];
    });
    // Forward reselects too: the original button owns scroll-to-top/refresh.
    [host fnSelectType:type];
    if(self.nativeBar!=bar || adapter(self)!=host)return;
    [self syncSelection];
}
- (void)restoreHost:(UIView *)host {
    FNEndObservation(self.nativeBar);
    if(!self.originalOpacities)return;
    restoreAppearance(self,host);
    self.originalOpacities=nil;self.originalBackdropVisibility=nil;self.originalBackground=nil;
    self.nativeBar.delegate=nil;
    [self.nativeBar removeFromSuperview];
}
- (void)refresh {
    id<FNTabHost> host=adapter(self);
    UIView *container=[host fnContainer];
    UITabBar *bar=self.nativeBar;
    UIView *previous=bar.superview;
    BOOL usable=container && bar && indexFor(self,[host fnSelectedType])>=0;
    if(self.originalOpacities){
        if(!usable || previous!=container)[self restoreHost:previous];
        else restoreAppearance(self,container);
    }
    if(!usable)return;
    self.originalBackground=container.backgroundColor;
    self.originalOpacities=[NSMapTable weakToStrongObjectsMapTable];
    self.originalBackdropVisibility=[NSMapTable weakToStrongObjectsMapTable];
    container.backgroundColor=UIColor.clearColor;
    for(UIView *v in [host fnButtons]){
        if(v==bar || v==container || [self.originalOpacities objectForKey:v])continue;
        [self.originalOpacities setObject:@(v.layer.opacity) forKey:v];v.layer.opacity=0;
    }
    for(UIView *v in [host fnBackdrops]){
        if(v==bar || v==container || [self.originalBackdropVisibility objectForKey:v])continue;
        [self.originalBackdropVisibility setObject:@(v.hidden) forKey:v];v.hidden=YES;
    }
    bar.delegate=self;bar.frame=container.bounds;
    bar.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    if(bar.superview!=container)[container addSubview:bar];
    [self syncSelection];
}
@end
