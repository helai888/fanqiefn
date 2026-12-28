#import "FNGlassPreviewView.h"
#import "PreviewLayout.h"
#import "FNSettings.h"
#import <objc/runtime.h>
#import "FNLegacyGlassView.h"
#import "GlassSymbols.h"
#import "SettingsCatalog.h"

static char materialKey,selectionKey,displayKey;
void FNPreviewSetMode(FNGlassPreviewView *view,FNGlassMode mode){
    if(!fnGlassModeValid(mode))return;
    objc_setAssociatedObject(view,&displayKey,@(mode),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [view refresh];
}
void FNPreviewSetDraft(FNGlassPreviewView *view,BOOL material,int value){
    if(!fnPercent(value))return;
    objc_setAssociatedObject(view,material?&materialKey:&selectionKey,@(value),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [view refresh];
}
int FNPreviewGetDraft(FNGlassPreviewView *view,BOOL material){
    NSNumber *value=objc_getAssociatedObject(view,material?&materialKey:&selectionKey);
    if(value)return value.intValue;
    FNValues v=FNReadSettings();
    return material?v.material:v.selection;
}
static CGRect previewRect(FNCardFrame f){return CGRectMake(f.x,f.y,f.width,f.height);}

@implementation FNGlassPreviewView {
    UIView *_plate;
    UIStackView *_covers;
    UIStackView *_tabs;
    UIView *_selectionPlate;
    NSArray<UIImageView *> *_glyphs;
    NSArray<UILabel *> *_captions;
    BOOL _showSelection;
}
- (instancetype)initWithSelection:(BOOL)selection {
    self=[super initWithFrame:CGRectZero];
    if(!self)return nil;
    _showSelection=selection;
    self.backgroundColor=UIColor.secondarySystemBackgroundColor;
    self.layer.cornerRadius=16;
    self.clipsToBounds=YES;
    self.isAccessibilityElement=YES;
    self.accessibilityLabel=@"液态玻璃预览";
    // Sample strings only; the original labels are not yet verified.
    NSArray *titles=@[@"山海",@"星河",@"朝阳"];
    NSArray *colors=@[UIColor.systemIndigoColor,UIColor.systemTealColor,UIColor.systemOrangeColor];
    _covers=[[UIStackView alloc] initWithFrame:CGRectZero];
    _covers.distribution=UIStackViewDistributionFillEqually;
    _covers.spacing=5;
    for(NSUInteger i=0;i<titles.count;i++){
        UILabel *label=[[UILabel alloc] initWithFrame:CGRectZero];
        label.text=titles[i];label.backgroundColor=colors[i];
        label.font=[UIFont boldSystemFontOfSize:25];label.textColor=UIColor.whiteColor;
        label.textAlignment=NSTextAlignmentCenter;label.numberOfLines=2;
        label.layer.cornerRadius=8;label.clipsToBounds=YES;
        [_covers addArrangedSubview:label];
    }
    [self addSubview:_covers];
    FNLegacyGlassView *plate=[[FNLegacyGlassView alloc] initWithFrame:CGRectZero];
    _plate=plate;_plate.userInteractionEnabled=NO;
    [self addSubview:_plate];
    _selectionPlate=[UIView new];
    _selectionPlate.userInteractionEnabled=NO;
    [plate.contentView addSubview:_selectionPlate];
    _tabs=[[UIStackView alloc] initWithFrame:CGRectZero];
    _tabs.distribution=UIStackViewDistributionFillEqually;
    NSMutableArray<UIImageView *> *glyphs=[NSMutableArray array];
    NSMutableArray<UILabel *> *captions=[NSMutableArray array];
    NSInteger slots[]={0,3,4};
    NSArray<NSString *> *labels=fnBottomLabels();
    for(NSUInteger i=0;i<sizeof(slots)/sizeof(slots[0]);i++){
        BOOL selected=selection && i==1;
        UIImageView *glyph=[[UIImageView alloc] initWithImage:fnGlassGlyph(fnGlassSymbolForSlot(slots[i]),selected,20)];
        glyph.accessibilityIdentifier=[@"glass.preview." stringByAppendingString:fnGlassSymbolForSlot(slots[i])];
        glyph.translatesAutoresizingMaskIntoConstraints=NO;
        glyph.contentMode=UIViewContentModeScaleAspectFit;
        NSLayoutConstraint *glyphHeight=[glyph.heightAnchor constraintEqualToConstant:21];
        glyphHeight.priority=999; // Vertical stack can collapse hidden glyphs.
        [NSLayoutConstraint activateConstraints:@[glyphHeight,[glyph.widthAnchor constraintEqualToConstant:26]]];
        UILabel *label=[UILabel new];
        label.accessibilityIdentifier=@"glass.preview.caption";
        label.text=labels[slots[i]];label.textAlignment=NSTextAlignmentCenter;
        label.font=[UIFont systemFontOfSize:11 weight:selected?UIFontWeightSemibold:UIFontWeightRegular];
        UIStackView *content=[[UIStackView alloc] initWithArrangedSubviews:@[glyph,label]];
        content.axis=UILayoutConstraintAxisVertical;
        content.alignment=UIStackViewAlignmentCenter;
        content.spacing=2;
        content.translatesAutoresizingMaskIntoConstraints=NO;
        UIView *slot=[UIView new];
        [slot addSubview:content];
        [NSLayoutConstraint activateConstraints:@[[content.centerXAnchor constraintEqualToAnchor:slot.centerXAnchor],
            [content.centerYAnchor constraintEqualToAnchor:slot.centerYAnchor]]];
        [_tabs addArrangedSubview:slot];
        [glyphs addObject:glyph];[captions addObject:label];
    }
    _glyphs=[glyphs copy];_captions=[captions copy];
    [plate.contentView addSubview:_tabs];
    self.accessibilityValue=selection?@"书城、书架（选中）、我的":@"书城、书架、我的";
    [self reloadMaterial];
    return self;
}
- (CGSize)sizeThatFits:(CGSize)size {return CGSizeMake(size.width,FNPreviewHeight);}
- (void)layoutSubviews {
    [super layoutSubviews];
    FNPreviewLayout layout;
    if(!fnPreviewLayout(self.bounds.size.width,self.bounds.size.height,&layout))return;
    _covers.frame=previewRect(layout.covers);
    _plate.frame=previewRect(layout.plate);
    CGFloat inset=MIN(4,CGRectGetWidth(_plate.bounds)*.1);
    CGRect tabs=CGRectInset(_plate.bounds,inset,0);
    _tabs.frame=tabs;
    CGFloat width=CGRectGetWidth(tabs)/MAX((NSUInteger)1,_glyphs.count);
    _selectionPlate.frame=CGRectInset(CGRectMake(CGRectGetMinX(tabs)+width,CGRectGetMinY(tabs),width,CGRectGetHeight(tabs)),MIN(3,width*.1),4);
    _selectionPlate.layer.cornerRadius=CGRectGetHeight(_selectionPlate.bounds)*.5;
    _selectionPlate.layer.cornerCurve=kCACornerCurveContinuous;
    [(FNLegacyGlassView *)_plate updateWithCornerRadius:layout.plate.height*.5];
    [self refresh];
}
- (void)reloadMaterial {
    [(FNLegacyGlassView *)_plate updateWithCornerRadius:25];
    [self refresh];
}
- (void)refresh {
    CGFloat material=FNPreviewGetDraft(self,YES);
    CGFloat intensity=FNPreviewGetDraft(self,NO);
    NSNumber *draftMode=objc_getAssociatedObject(self,&displayKey);
    FNGlassMode mode=draftMode?(FNGlassMode)draftMode.intValue:FNReadGlassMode();
    for(UIView *child in _plate.subviews){
        if([child isKindOfClass:UIVisualEffectView.class]){
            ((UIVisualEffectView *)child).effect=material>0?[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]:nil;
            child.backgroundColor=[UIColor.systemBackgroundColor colorWithAlphaComponent:material/250.0];
        }
    }
    BOOL modern=NO;
    if(@available(iOS 26.0,*))modern=YES;
    _selectionPlate.hidden=!_showSelection || intensity<=0;
    _selectionPlate.backgroundColor=[UIColor.systemBlueColor colorWithAlphaComponent:intensity/500.0];
    for(NSUInteger i=0;i<_glyphs.count;i++){
        UIColor *ink=i==1 && _showSelection && intensity>0?UIColor.systemBlueColor:UIColor.labelColor;
        BOOL showIcon=fnGlassShowsIcon(mode),showText=fnGlassShowsText(mode);
        _glyphs[i].hidden=!showIcon;
        _captions[i].hidden=!showText;
        _glyphs[i].tintColor=ink;
        _captions[i].textColor=ink;
        _captions[i].font=[UIFont systemFontOfSize:mode==FNGlassTextOnly?14:11
            weight:i==1 && _showSelection?UIFontWeightSemibold:UIFontWeightRegular];
        CGFloat scale=fnPreviewScale((int)i,_showSelection,modern,intensity);
        _glyphs[i].transform=CGAffineTransformMakeScale(scale,scale);
        CGFloat textScale=mode==FNGlassTextOnly?scale:1;
        _captions[i].transform=CGAffineTransformMakeScale(textScale,textScale);
    }
}
@end
