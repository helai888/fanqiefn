#import "FNLegacyGlassView.h"
#import "FNBackdropActionDelegate.h"
#import "GlassGeometry.h"

@implementation FNLegacyGlassView {
    CALayer *_backdrop;
    CAShapeLayer *_backdropMask;
    UIImageView *_fill;
    NSString *_fillKey;
    CGFloat _cornerRadius;
    UIView *_contentView;
}
@synthesize contentView=_contentView;
- (instancetype)initWithFrame:(CGRect)frame {
    self=[super initWithFrame:frame];
    if(!self)return nil;
    self.backgroundColor=UIColor.clearColor;
    self.clipsToBounds=NO;
    self.layer.masksToBounds=NO;
    self.layer.cornerCurve=kCACornerCurveContinuous;
    self.layer.shadowColor=UIColor.blackColor.CGColor;
    self.layer.shadowRadius=14;
    self.layer.shadowOffset=CGSizeMake(0,5);
    self.layer.shadowOpacity=fnGlassOpacity(NO);
    // Keep the delegate alive: CALayer.delegate does not retain it.
    static FNBackdropActionDelegate *actions;
    if(!actions)actions=[FNBackdropActionDelegate new];
    _backdrop=[CALayer layer];
    _backdrop.delegate=actions;
    _backdropMask=[CAShapeLayer layer];
    _backdropMask.fillColor=UIColor.blackColor.CGColor;
    _backdrop.mask=_backdropMask;
    [self.layer insertSublayer:_backdrop atIndex:0];
    UIVisualEffect *effect=nil;
#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if(@available(iOS 26.0,*)){
        effect=[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
    }
#endif
    if(!effect)effect=[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    UIVisualEffectView *material=[[UIVisualEffectView alloc] initWithEffect:effect];
    material.frame=self.bounds;
    material.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    material.clipsToBounds=YES;
    [self addSubview:material];
    _contentView=material.contentView;
    _fill=[[UIImageView alloc] initWithFrame:self.bounds];
    _fill.userInteractionEnabled=NO;
    _fill.accessibilityElementsHidden=YES;
    _fill.autoresizingMask=material.autoresizingMask;
    [self addSubview:_fill];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect rect=self.bounds;
    CGFloat r=fnGlassRadius(_cornerRadius,rect.size.height);
    UIBezierPath *path=[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:r];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _backdrop.frame=rect;
    _backdropMask.frame=_backdrop.bounds;
    _backdropMask.path=[UIBezierPath bezierPathWithRoundedRect:_backdrop.bounds cornerRadius:r].CGPath;
    self.layer.shadowPath=path.CGPath;
    self.layer.cornerRadius=r;
    _backdrop.cornerRadius=r;
    for(UIView *child in self.subviews){
        if([child isKindOfClass:UIVisualEffectView.class]){
            child.layer.cornerRadius=r;
            break;
        }
    }
    _fill.frame=rect;
    [CATransaction commit];
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if(previous.userInterfaceStyle!=self.traitCollection.userInterfaceStyle)
        [self updateWithCornerRadius:_cornerRadius];
}
- (void)updateWithCornerRadius:(CGFloat)radius {
    BOOL changed=radius!=_cornerRadius;
    _cornerRadius=radius;
    self.layer.shadowOpacity=fnGlassOpacity(self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark);
    if(changed)[self setNeedsLayout];
}
@end
