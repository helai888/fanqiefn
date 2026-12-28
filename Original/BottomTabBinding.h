#pragma once
#import "BottomTabRules.h"
#import "GlassSymbols.h"
// Included by FNConfigFileOperation.m. Bind only an explicitly supplied host.
static char bottomBindingKey;
static NSHashTable<UITabBarController *> *fnBoundBottomHosts(void){
    static NSHashTable *hosts;
    static dispatch_once_t once;
    dispatch_once(&once, ^{hosts=[NSHashTable weakObjectsHashTable];});
    return hosts;
}
static BOOL fnSameTabList(NSArray *a,NSArray *b){
    if(a.count!=b.count)return NO;
    for(NSUInteger i=0;i<a.count;i++)if(a[i]!=b[i])return NO;
    return YES;
}
static void fnApplyBottomTabs(UITabBarController *host,unsigned hidden,BOOL glassEnabled,FNGlassMode mode,BOOL detach){
    NSMutableDictionary *state=objc_getAssociatedObject(host,&bottomBindingKey);
    if(!state)return;
    NSArray *baseline=state[@"baseline"],*last=state[@"last"],*slots=state[@"slots"];
    if(detach || !fnSameTabList(host.viewControllers,last)){
        fnRestoreGlassImages(state);
        [fnBoundBottomHosts() removeObject:host];
        objc_setAssociatedObject(host,&bottomBindingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if(!detach || !fnSameTabList(host.viewControllers,last))return;
    }
    if(!detach)fnApplyGlassImages(state,glassEnabled,mode,fnCurrent());
    int mapping[16];
    for(NSUInteger i=0;i<slots.count;i++)mapping[i]=[slots[i] intValue];
    unsigned visible=fnBottomVisible(mapping,(unsigned)slots.count,hidden);
    NSMutableArray *next=[NSMutableArray array];
    for(NSUInteger i=0;i<baseline.count;i++)if(visible & (1u<<i))[next addObject:baseline[i]];
    if(fnSameTabList(last,next))return;
    UIViewController *selected=host.selectedViewController;
    state[@"last"]=[next copy];
    [host setViewControllers:next animated:NO];
    if(!fnSameTabList(host.viewControllers,next))return;
    UIViewController *desired=selected && [next indexOfObjectIdenticalTo:selected]!=NSNotFound?selected:next.firstObject;
    if(host.selectedViewController!=desired)host.selectedViewController=desired;
}
void FNUnbindBottomTabs(UITabBarController *host){
    if(host && NSThread.isMainThread)fnApplyBottomTabs(host,0,NO,FNGlassTextAndIcon,YES);
}
BOOL FNBindBottomTabs(UITabBarController *host,NSArray<NSNumber *> *slots){
    if(!host || !NSThread.isMainThread)return NO;
    NSMutableDictionary *existing=objc_getAssociatedObject(host,&bottomBindingKey);
    NSArray *current=[host.viewControllers copy];
    BOOL owns=existing && fnSameTabList(current,existing[@"last"]);
    NSArray *baseline=owns?existing[@"baseline"]:current;
    if(!baseline.count || baseline.count!=slots.count || slots.count>16)return NO;
    unsigned seen=0;
    for(NSNumber *slot in slots){
        if(![slot isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)slot)==CFBooleanGetTypeID())return NO;
        double n=slot.doubleValue;
        if(n!=-1 && !fnChoiceNumber(n,FNChoiceCount-1))return NO;
        if(n>=0){unsigned bit=1u<<(int)n;if(seen&bit)return NO;seen|=bit;}
    }
    if(!seen)return NO;
    if(existing)fnRestoreGlassImages(existing);
    objc_setAssociatedObject(host,&bottomBindingKey,[@{@"baseline":baseline,@"last":current,@"slots":[slots copy]} mutableCopy],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [fnBoundBottomHosts() addObject:host];
    NSDictionary *config=fnCurrent();
    fnApplyBottomTabs(host,(unsigned)fnNavigation(config).bottomHidden,fnGlass(config).enabled && [config[@"master"] boolValue],fnGlassMode(config),NO);
    return YES;
}
static void fnRefreshBottomTabs(unsigned hidden,BOOL glassEnabled,FNGlassMode mode){
    for(UITabBarController *host in fnBoundBottomHosts().allObjects)fnApplyBottomTabs(host,hidden,glassEnabled,mode,NO);
}
// Call once during launch, not when preferences change or the app resumes.
BOOL FNApplyLaunchChoice(UITabBarController *host){
    if(!host || !NSThread.isMainThread)return NO;
    NSDictionary *state=objc_getAssociatedObject(host,&bottomBindingKey);
    int launch=FNReadNavigationSettings().start;
    if(!state || !launch || !fnSameTabList(host.viewControllers,state[@"last"]))return NO;
    NSUInteger index=[state[@"slots"] indexOfObject:@(launch-1)];
    if(index==NSNotFound)return NO;
    UIViewController *target=[state[@"baseline"] objectAtIndex:index];
    if([host.viewControllers indexOfObjectIdenticalTo:target]==NSNotFound)return NO;
    host.selectedViewController=target;
    return host.selectedViewController==target;
}
