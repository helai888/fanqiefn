#import "FNIconHost.h"
#import "FNLegacyLensGestureHandler.h"
#import "LegacyLensRules.h"

// A weak target breaks the display-link retention cycle.
@interface FNLensClock : NSObject
@property(nonatomic,weak) FNLegacyLensGestureHandler *owner;
@property(nonatomic,copy) NSArray *buttons;
@property(nonatomic,weak) UIView *plate;
@property(nonatomic) CGSize initialSize;
@property(nonatomic) FNLensLayout layout;
@end
@implementation FNLensClock
- (void)tick:(CADisplayLink *)link {
    FNLegacyLensGestureHandler *owner=self.owner;
    if(owner)[owner updateLensTint];else [link invalidate];
}
@end
static UIView<FNLensHost> *hostFor(FNLegacyLensGestureHandler *handler){
    id host=handler.bar;
    return [host conformsToProtocol:@protocol(FNLensHost)]?host:nil;
}
static UIView *rootFor(UIView<FNLensHost> *host){
    return [host respondsToSelector:@selector(fnLensContainer)]?[host fnLensContainer]:host;
}
static void commitButton(FNLegacyLensGestureHandler *owner,UIView<FNLensHost> *host,UIView *button){
    __weak FNLegacyLensGestureHandler *weakOwner=owner;
    __weak UIView<FNLensHost> *weakHost=host;
    __block NSInteger lastType=0;
    FNObserveSelection(host,^{
        UIView<FNLensHost> *current=weakHost;
        if(!current || hostFor(weakOwner)!=current)return;
        FNRenderIcons(rootFor(current));
        if([current conformsToProtocol:@protocol(FNIconHost)]){
            NSInteger actual=[(id<FNIconHost>)current fnSelectedType];
            if(actual!=lastType){lastType=actual;fnPublishIcon(current);}
        }
    });
    [host fnLensSelect:button];
    if(hostFor(owner)!=host)return;
    if([host conformsToProtocol:@protocol(FNIconHost)])lastType=[(id<FNIconHost>)host fnSelectedType];
    FNRenderIcons(rootFor(host));
    fnPublishIcon(host);
}
static NSArray *visible(UIView<FNLensHost> *host){
    NSMutableArray *buttons=[NSMutableArray array];
    for(UIView *v in [host fnLensButtons]){
        CGSize size=v.bounds.size;
        if(fnLensVisible([v isDescendantOfView:rootFor(host)],v.hidden,size.width,size.height))[buttons addObject:v];
    }
    return buttons;
}
// The overlay owns the gesture snapshot, not the host bar.
@interface FNLensOverlay : UIView
@property(nonatomic,strong) FNLensClock *clock;
@end
@implementation FNLensOverlay @end
static BOOL ready(UIView<FNLensHost> *host){
    UIView *plate=[host fnLensPlate];
    return host.window && !host.hidden && plate.window==host.window && !plate.hidden &&
        plate.bounds.size.width>8 && plate.bounds.size.height>6;
}
static FNLensLayout measure(NSArray *buttons,UIView *plate){
    FNLensLayout layout={0};
    if(buttons.count>10)return layout;
    for(UIView *button in buttons){
        CGRect frame=[button convertRect:button.bounds toView:plate];
        layout.slots[layout.count++]=fnLensClip(frame.origin.x-plate.bounds.origin.x,
            frame.size.width,plate.bounds.size.width);
    }
    return layout;
}
static BOOL snapshotValid(FNLensClock *clock,UIView<FNLensHost> *host){
    UIView *plate=[host fnLensPlate];
    CGSize size=plate.bounds.size;
    return clock && fnLensSnapshotValid(clock.plate==plate,[clock.buttons isEqualToArray:visible(host)],
        size.width,size.height,clock.initialSize.width,clock.initialSize.height) &&
        fnLensSameLayout(clock.layout,measure(clock.buttons,plate));
}
@implementation FNLegacyLensGestureHandler
- (instancetype)init {
    self=[super init];
    if(self)[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(resignActive:) name:UIApplicationWillResignActiveNotification object:nil];
    return self;
}
- (void)resignActive:(id)notification { [self cancelLensTint]; }
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self stopLensTint];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    UIView<FNLensHost> *host=hostFor(self);
    return ready(host) && [touch.view isDescendantOfView:rootFor(host)];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    UIView<FNLensHost> *host=hostFor(self);
    if(!ready(host) || ![recognizer isKindOfClass:UIPanGestureRecognizer.class] || self.visibleButtonCount<2)return NO;
    CGPoint v=[(UIPanGestureRecognizer *)recognizer velocityInView:rootFor(host)];
    return fnLensHorizontal(v.x,v.y);
}
- (NSInteger)visibleButtonCount {return (NSInteger)visible(hostFor(self)).count;}
- (CGRect)slotFrameAtIndex:(NSInteger)i count:(NSInteger)n plate:(UIView *)plate {
    FNLensRect r=fnLensRect(plate.bounds.size.width,plate.bounds.size.height,n,i);
    FNLensClock *clock=((FNLensOverlay *)_tintOverlay).clock;
    if(clock && clock.plate==plate && clock.layout.count==n && i>=0 && i<n){
        FGLensSlot measured=clock.layout.slots[i];
        r.x=measured.x;r.width=measured.width;
    }
    return CGRectMake(r.x,r.y,r.width,r.height);
}
- (void)selectTabAtIndex:(NSInteger)i {
    UIView<FNLensHost> *host=hostFor(self);
    NSArray *buttons=visible(host);
    if(i>=0 && (NSUInteger)i<buttons.count){
        commitButton(self,host,buttons[i]);
    }
}
- (void)stopLensTint {
    [_tintDisplayLink invalidate];_tintDisplayLink=nil;
    for(NSUInteger i=0;i<_tintSources.count;i++){
        UILabel *label=_tintSources[i];
        if(label.layer.mask!=_titleCutoutMasks[i])continue;
        id original=_originalTitleMasks[i];
        label.layer.mask=original==NSNull.null?nil:original;
    }
    [_tintOverlay removeFromSuperview];
    _tintOverlay=nil;_tintMask=nil;_tintSources=nil;_tintDeadline=0;
    _originalTitleMasks=nil;_titleCutoutMasks=nil;
}
- (void)cancelLensTint {
    FNEndObservation(hostFor(self));
    [self stopLensTint];
    [hostFor(self) setNeedsLayout];
}
- (void)beginLensTint {
    [self stopLensTint];
    UIView<FNLensHost> *host=hostFor(self);
    if(!ready(host))return;
    UIView *plate=[host fnLensPlate];
    FNLensOverlay *overlay=[[FNLensOverlay alloc] initWithFrame:plate.bounds];
    overlay.clock=[FNLensClock new];overlay.clock.owner=self;overlay.clock.plate=plate;
    overlay.clock.buttons=visible(host);overlay.clock.initialSize=plate.bounds.size;
    FNLensLayout layout=measure(overlay.clock.buttons,plate);
    if(!fnLensLayoutValid(&layout,plate.bounds.size.width))return;
    overlay.clock.layout=layout;
    overlay.userInteractionEnabled=NO;overlay.accessibilityElementsHidden=YES;
    overlay.backgroundColor=[UIColor.systemBlueColor colorWithAlphaComponent:.12];
    _tintOverlay=overlay;_tintMask=[CAShapeLayer layer];_tintMask.fillColor=UIColor.whiteColor.CGColor;
    overlay.layer.mask=_tintMask;
    _tintSources=[NSMutableArray array];_originalTitleMasks=[NSMutableArray array];_titleCutoutMasks=[NSMutableArray array];
    for(UIView *button in overlay.clock.buttons){
        UILabel *source=[host fnLensTitle:button];
        if(!source || source.hidden || ![source isDescendantOfView:rootFor(host)])continue;
        UILabel *copy=[[UILabel alloc] initWithFrame:CGRectZero];
        copy.text=source.text;copy.font=source.font;copy.textAlignment=source.textAlignment;
        copy.textColor=UIColor.systemBlueColor;
        [overlay addSubview:copy];
        [_tintSources addObject:source];[_originalTitleMasks addObject:source.layer.mask?:NSNull.null];
        CAShapeLayer *cut=[CAShapeLayer layer];cut.fillRule=kCAFillRuleEvenOdd;
        [_titleCutoutMasks addObject:cut];source.layer.mask=cut;
    }
    [plate addSubview:overlay];
    _tintDisplayLink=[CADisplayLink displayLinkWithTarget:overlay.clock selector:@selector(tick:)];
    [_tintDisplayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
- (void)updateLensTint {
    FNLensOverlay *overlay=(id)_tintOverlay;
    if(!overlay)return;
    UIView<FNLensHost> *host=hostFor(self);
    if(!ready(host) || !snapshotValid(overlay.clock,host) || fnLensExpired(CACurrentMediaTime(),_tintDeadline)){
        [self stopLensTint];return;
    }
    CGRect lens=_tintMask.frame;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(NSUInteger i=0;i<_tintSources.count;i++){
        UILabel *source=_tintSources[i];UIView *copy=overlay.subviews[i];
        copy.frame=[source convertRect:source.bounds toView:overlay];
        CAShapeLayer *cut=_titleCutoutMasks[i];cut.frame=source.bounds;
        UIBezierPath *path=[UIBezierPath bezierPathWithRect:cut.bounds];
        CGRect hole=[overlay convertRect:lens toView:source];
        [path appendPath:[UIBezierPath bezierPathWithRoundedRect:hole cornerRadius:hole.size.height*.5]];
        cut.path=path.CGPath;
    }
    [CATransaction commit];
}
- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView<FNLensHost> *host=hostFor(self);UIView *plate=[host fnLensPlate];
    NSInteger n=self.visibleButtonCount;
    BOOL ended=pan.state==UIGestureRecognizerStateEnded;
    if(!ready(host) || n<2 || (!ended && pan.state!=UIGestureRecognizerStateBegan && pan.state!=UIGestureRecognizerStateChanged)){
        [self cancelLensTint];return;
    }
    if(pan.state==UIGestureRecognizerStateBegan)[self beginLensTint];
    FNLensClock *clock=((FNLensOverlay *)_tintOverlay).clock;
    if(!snapshotValid(clock,host)){[self cancelLensTint];return;}
    double x=[pan locationInView:plate].x-plate.bounds.origin.x,w=plate.bounds.size.width;
    FNLensLayout layout=clock.layout;
    NSInteger index=__builtin_isfinite(x)?fgMeasuredIndex(layout.slots,layout.count,x,-1):-1;
    if(index<0){[self cancelLensTint];return;}
    CGRect slot=[self slotFrameAtIndex:index count:n plate:plate];
    if(!ended)slot.origin.x=fnLensDragX(x,w,slot.size.width);
    [CATransaction begin];[CATransaction setDisableActions:YES];
    _tintMask.frame=slot;
    _tintMask.path=[UIBezierPath bezierPathWithRoundedRect:_tintMask.bounds cornerRadius:slot.size.height*.5].CGPath;
    [CATransaction commit];
    if(ended){
        _tintDeadline=fnLensDeadline(CACurrentMediaTime());
        commitButton(self,host,clock.buttons[index]);
        [host setNeedsLayout];
    }
    [self updateLensTint];
}
@end
