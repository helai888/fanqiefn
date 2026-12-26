#import "FNHomeHost.h"
#import "FNIconHost.h"
#import "FNNativeHomeTabBar.h"
#import "FNNativeTabBarBridge.h"
#import "HostRules.h"
#import "../StabilityRules.h"
#import "FNLegacyLensGestureHandler.h"
#import <objc/runtime.h>

@protocol FNHomeSource <NSObject>
- (NSArray *)items;
- (NSArray *)tabBarButtons;
- (NSInteger)selectIndex;
@end
@protocol FNHomeItem <NSObject>
- (int)type;
- (NSString *)title;
- (UIView *)tabBarButton;
@end
static char homeKey,statusKey;
NSString *FNHomeStatus(UIView *container){
    return objc_getAssociatedObject(container,&statusKey)?:@"等待首页底栏刷新";
}
static BOOL recordStatus(UIView *container,NSString *text){
    if(container)objc_setAssociatedObject(container,&statusKey,text,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return NO;
}
@class FNHomeHost;
@interface FNHomeLens : UIView <FNLensHost>
@property(nonatomic,weak) FNHomeHost *owner;
@end
@interface FNHomeHost : NSObject <FNTabHost>
@property(nonatomic,weak) UIView<FNHomeSource> *container;
@property(nonatomic,strong) FNNativeTabBarBridge *bridge;
@property(nonatomic,copy) NSArray *titles;
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic) BOOL updating,forwarding;
@property(nonatomic,strong) FNHomeLens *plate;
@property(nonatomic,strong) FNLegacyLensGestureHandler *lens;
@property(nonatomic,strong) UIPanGestureRecognizer *pan;
@property(nonatomic,copy) NSArray *classicTypes;
@end

// Only forward to the original control when the item and button agree.
static UIControl *buttonAt(UIView<FNHomeSource> *bar,NSUInteger i){
    NSArray *items=bar.items,*buttons=bar.tabBarButtons;
    if(i>=items.count || buttons.count!=items.count)return nil;
    id model=items[i];
    if(![model respondsToSelector:@selector(tabBarButton)])return nil;
    UIView *v=[(id<FNHomeItem>)model tabBarButton];
    if(v!=buttons[i] || v==bar || ![v isKindOfClass:UIControl.class] || v.hidden || ![v isDescendantOfView:bar])return nil;
    UIControl *control=(id)v;
    return control.enabled && control.userInteractionEnabled &&
        fgControlAction(control.allControlEvents,UIControlEventTouchUpInside,UIControlEventPrimaryActionTriggered)?control:nil;
}
@implementation FNHomeLens
- (void)didMoveToWindow{
    [super didMoveToWindow];
    if(!self.window && self.superview)FNRenderIcons(self.owner.container);
}
- (UIView *)fnLensContainer{return self.owner.container;}
- (UIView *)fnLensPlate{return self;}
- (NSArray *)fnLensButtons{return self.owner.container.tabBarButtons;}
// Custom glyph views already paint the titles. Never clone the muted UIKit labels.
- (UILabel *)fnLensTitle:(UIView *)button{return nil;}
- (void)fnLensSelect:(UIView *)button{
    FNHomeHost *host=self.owner;
    NSUInteger i=[host.container.tabBarButtons indexOfObjectIdenticalTo:button];
    if(i<host.classicTypes.count)[host fnSelectType:[host.classicTypes[i] integerValue]];
}
@end
@implementation FNHomeHost
- (UIView *)fnContainer{return self.container;}
- (NSArray *)fnButtons{return self.container.tabBarButtons;}
- (NSArray *)fnBackdrops{return @[];}
- (NSInteger)fnSelectedType{
    UIView<FNHomeSource> *bar=self.container;
    NSInteger i=bar.selectIndex;
    NSArray *items=bar.items;
    if(i<0 || (NSUInteger)i>=items.count || ![items[i] respondsToSelector:@selector(type)])return __LONG_MAX__;
    return [(id<FNHomeItem>)items[i] type];
}
- (void)fnSelectType:(NSInteger)type{
    UIView<FNHomeSource> *bar=self.container;
    if(!bar.window || bar.window!=self.window || self.updating)return;
    NSArray *items=bar.items;
    NSArray *types=self.bridge.types?:self.classicTypes;
    if(self.forwarding || items.count!=types.count)return;
    for(NSUInteger i=0;i<items.count;i++){
        if(![items[i] respondsToSelector:@selector(type)] || [(id<FNHomeItem>)items[i] type]!=[types[i] integerValue])return;
    }
    for(NSUInteger i=0;i<items.count;i++)if([types[i] integerValue]==type){
        UIControl *control=buttonAt(bar,i);
        NSUInteger action=fgControlAction(control.allControlEvents,UIControlEventTouchUpInside,UIControlEventPrimaryActionTriggered);
        if(!action)return;
        self.forwarding=YES;
        @try {[control sendActionsForControlEvents:action];}
        @finally {self.forwarding=NO;}
        return;
    }
}
- (void)detach{
    if(self.lens){
        [self.lens cancelLensTint];self.lens.bar=nil;self.pan.delegate=nil;
        if(self.pan)[self.pan.view removeGestureRecognizer:self.pan];
        [self.plate removeFromSuperview];self.plate.owner=nil;
        self.lens=nil;self.plate=nil;self.pan=nil;self.classicTypes=nil;
    }
    FNNativeTabBarBridge *old=self.bridge;
    self.bridge=nil;old.controller=nil;
    [old restoreHost:self.container];
    self.window=nil;self.titles=nil;
}
- (BOOL)mountLens:(NSArray *)types{
    UIView *bar=self.container;
    if(self.lens && self.plate.superview==bar && self.window==bar.window && self.pan.view==bar &&
       [self.classicTypes isEqualToArray:types])return YES;
    [self detach];
    for(UIGestureRecognizer *gesture in bar.gestureRecognizers)
        if([(id)gesture.delegate isKindOfClass:FNLegacyLensGestureHandler.class])return NO;
    self.window=bar.window;self.classicTypes=types;
    self.plate=[[FNHomeLens alloc] initWithFrame:bar.bounds];self.plate.owner=self;
    self.plate.userInteractionEnabled=NO;self.plate.accessibilityElementsHidden=YES;
    self.plate.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [bar addSubview:self.plate];
    self.lens=[FNLegacyLensGestureHandler new];self.lens.bar=(id)self.plate;
    self.pan=[[UIPanGestureRecognizer alloc] initWithTarget:self.lens action:@selector(handlePan:)];
    self.pan.minimumNumberOfTouches=2;self.pan.maximumNumberOfTouches=2;
    self.pan.delegate=self.lens;[bar addGestureRecognizer:self.pan];
    return self.pan.view==bar;
}
- (BOOL)refresh:(BOOL)native{
    UIView<FNHomeSource> *bar=self.container;
    NSArray *items=bar.items,*buttons=bar.tabBarButtons;
    if(![items isKindOfClass:NSArray.class] || ![buttons isKindOfClass:NSArray.class] || items.count<2 || items.count>5)return recordStatus(bar,@"标签列表无效或数量不在 2–5 项之间");
    for(UIView *child in bar.subviews)if([child isKindOfClass:FNNativeHomeTabBar.class] && child!=self.bridge.nativeBar)return recordStatus(bar,@"已有其他原生底栏");
    long ids[5];
    NSMutableArray *types=[NSMutableArray array],*titles=[NSMutableArray array];
    for(NSUInteger i=0;i<items.count;i++){
        id model=items[i];
        UIControl *button=buttonAt(bar,i);
        if(!button || [buttons indexOfObjectIdenticalTo:button]!=i || ![model respondsToSelector:@selector(type)] || ![model respondsToSelector:@selector(title)])return recordStatus(bar,@"按钮与标签不匹配，或按钮不支持点击转发");
        NSString *title=[(id<FNHomeItem>)model title];
        if(![title isKindOfClass:NSString.class] || !title.length)return recordStatus(bar,@"标签标题缺失");
        ids[i]=[(id<FNHomeItem>)model type];
        [types addObject:@(ids[i])];[titles addObject:title];
    }
    if(!fnHostReady(ids,items.count,buttons.count,bar.selectIndex))return recordStatus(bar,@"标签类型重复或选中位置无效");
    if(!native)return [self mountLens:types];
    FNNativeTabBarBridge *bridge=self.bridge;
    UITabBar *current=bridge.nativeBar;
    if(bridge && !fgUsableNative(current.window==bar.window && current.superview==bar,
        current.hidden,current.alpha,current.userInteractionEnabled,current.bounds.size.width,current.bounds.size.height))return recordStatus(bar,@"原生底栏不可见或不可交互");
    if(bridge && self.window==bar.window && bridge.nativeBar.superview==bar &&
       [bridge.types isEqualToArray:types] && [self.titles isEqualToArray:titles] &&
       bridge.originalOpacities.keyEnumerator.allObjects.count==buttons.count){
        BOOL same=YES;
        for(UIView *v in buttons)if(![bridge.originalOpacities objectForKey:v])same=NO;
        if(same){
            for(UIView *v in buttons)if(v.layer.opacity!=0){
                [bridge.originalOpacities setObject:@(v.layer.opacity) forKey:v];v.layer.opacity=0;
            }
            [bridge syncSelection];return YES;
        }
    }
    [self detach];
    NSMutableArray *nativeItems=[NSMutableArray array];
    for(NSUInteger i=0;i<types.count;i++){
        UITabBarItem *item=[[UITabBarItem alloc] initWithTitle:titles[i] image:nil tag:ids[i]];
        [nativeItems addObject:item];
    }
    self.window=bar.window;self.titles=titles;
    self.bridge=bridge=[FNNativeTabBarBridge new];
    bridge.controller=(id)self;bridge.types=types;
    bridge.nativeBar=[[FNNativeHomeTabBar alloc] initWithFrame:bar.bounds];
    bridge.nativeBar.items=nativeItems;
    [bridge refresh];
    return bridge.nativeBar.superview==bar;
}
@end
void FNHomeSelectionChanged(UIView *container){
    FNHomeHost *host=objc_getAssociatedObject(container,&homeKey);
    if(!host || host.updating || host.window!=container.window)return;
    host.updating=YES;
    @try {[host.bridge syncSelection];}
    @catch(id exception){[host detach];recordStatus(container,@"选择同步异常，已退出适配");}
    @finally {host.updating=NO;}
}
void FNUpdateHomeHost(UIView *container,BOOL native,BOOL classic){
    if(!container)return;
    FNHomeHost *host=objc_getAssociatedObject(container,&homeKey);
    if(host.updating)return;
    BOOL usable=(native || classic) && container.userInteractionEnabled && container.window && !container.hidden && container.bounds.size.width>0 && container.bounds.size.height>0 &&
        [container respondsToSelector:@selector(items)] && [container respondsToSelector:@selector(tabBarButtons)] && [container respondsToSelector:@selector(selectIndex)];
    recordStatus(container,usable?@"底栏装配未完成":(native||classic)?@"底栏尚未就绪或接口不匹配":@"底栏适配已暂停");
    if(!host && !usable)return;
    if(!host){
        host=[FNHomeHost new];host.container=(id)container;
        objc_setAssociatedObject(container,&homeKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    host.updating=YES;
    BOOL mounted=NO;
    @try {
        mounted=usable && [host refresh:native];
        if(mounted)recordStatus(container,native?@"原生底栏已挂载":@"经典镜片手势已挂载");
    }
    @finally {
        @try {if(!mounted)[host detach];}
        @finally {
            if(!mounted)objc_setAssociatedObject(container,&homeKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            host.updating=NO;
        }
    }
}
