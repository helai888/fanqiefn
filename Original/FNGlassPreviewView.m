#import "FNGlassPreviewView.h"
#import "PreviewLayout.h"
#import "FNSettings.h"
#import <objc/runtime.h>
#import "FNLegacyGlassView.h"
#import "GlassSymbols.h"
#import "SettingsCatalog.h"

static char materialKey,selectionKey,displayKey,sizesKey;
void FNPreviewSetSizes(FNGlassPreviewView *view,int icon,int text){
    if(!view)return;
    CGSize sizes=CGSizeMake(MAX(16,MIN(30,icon)),MAX(9,MIN(15,text)));
    objc_setAssociatedObject(view,&sizesKey,[NSValue valueWithCGSize:sizes],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [view refresh];
}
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
    FNLegacyGlassView *_plate;
    UIVisualEffectView *_materialView;
    UIVisualEffect *_materialEffect;
    NSUInteger _selectedIndex;
    NSArray<NSLayoutConstraint *> *_glyphHeights;
    CGFloat _renderedIconSize,_requiredPlateHeight;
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
    self.isAccessibilityElement=NO;
    _selectedIndex=3; // 书架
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
    _covers.accessibilityElementsHidden=YES;
    [self addSubview:_covers];
    _plate=[[FNLegacyGlassView alloc] initWithFrame:CGRectZero];
    for(UIView *child in _plate.subviews){
        if([child isKindOfClass:UIVisualEffectView.class]){
            _materialView=(UIVisualEffectView *)child;
            _materialEffect=_materialView.effect;
            break;
        }
    }
    [self addSubview:_plate];
    _selectionPlate=[UIView new];
    _selectionPlate.userInteractionEnabled=NO;
    [_plate.contentView addSubview:_selectionPlate];
    _tabs=[[UIStackView alloc] initWithFrame:CGRectZero];
    _tabs.distribution=UIStackViewDistributionFillEqually;
    NSMutableArray<UIImageView *> *glyphs=[NSMutableArray array];
    NSMutableArray<UILabel *> *captions=[NSMutableArray array];
    NSMutableArray<NSLayoutConstraint *> *heights=[NSMutableArray array];
    NSArray<NSString *> *labels=fnBottomLabels();
    __weak FNGlassPreviewView *weakPreview=self;
    for(NSUInteger i=0;i<labels.count;i++){
        UIImageView *glyph=[UIImageView new];
        glyph.accessibilityIdentifier=[@"glass.preview." stringByAppendingString:fnGlassSymbolForSlot(i)];
        glyph.translatesAutoresizingMaskIntoConstraints=NO;
        glyph.contentMode=UIViewContentModeScaleAspectFit;
        NSLayoutConstraint *glyphHeight=[glyph.heightAnchor constraintEqualToConstant:22];
        glyphHeight.priority=999; // Vertical stack can collapse hidden glyphs.
        [heights addObject:glyphHeight];
        [NSLayoutConstraint activateConstraints:@[glyphHeight,[glyph.widthAnchor constraintEqualToAnchor:glyph.heightAnchor multiplier:1.2]]];
        UILabel *label=[UILabel new];
        label.accessibilityIdentifier=@"glass.preview.caption";
        label.text=labels[i];label.textAlignment=NSTextAlignmentCenter;
        UIStackView *content=[[UIStackView alloc] initWithArrangedSubviews:@[glyph,label]];
        content.axis=UILayoutConstraintAxisVertical;
        content.alignment=UIStackViewAlignmentCenter;
        content.spacing=2;
        content.translatesAutoresizingMaskIntoConstraints=NO;
        content.userInteractionEnabled=NO;
        UIButton *slot=[UIButton buttonWithType:UIButtonTypeCustom];
        slot.accessibilityLabel=labels[i];
        [slot addAction:[UIAction actionWithHandler:^(UIAction *action){
            FNGlassPreviewView *preview=weakPreview;
            if(!preview || (preview->_showSelection && preview->_selectedIndex==i))return;
            preview->_showSelection=YES;
            preview->_selectedIndex=i;
            void (^update)(void)=^{
                [preview refresh];
                [preview layoutIfNeeded];
            };
            if(UIAccessibilityIsReduceMotionEnabled()){
                [UIView performWithoutAnimation:update];
            }else{
                [UIView animateWithDuration:.32 delay:0 usingSpringWithDamping:.85 initialSpringVelocity:0
                    options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction
                    animations:update completion:nil];
            }
        }] forControlEvents:UIControlEventTouchUpInside];
        [slot addSubview:content];
        [NSLayoutConstraint activateConstraints:@[[content.centerXAnchor constraintEqualToAnchor:slot.centerXAnchor],
            [content.centerYAnchor constraintEqualToAnchor:slot.centerYAnchor]]];
        [_tabs addArrangedSubview:slot];
        [glyphs addObject:glyph];[captions addObject:label];
    }
    _glyphs=[glyphs copy];_captions=[captions copy];
    _glyphHeights=[heights copy];
    [_plate.contentView addSubview:_tabs];
    [self reloadMaterial];
    return self;
}
- (CGSize)sizeThatFits:(CGSize)size {return CGSizeMake(size.width,FNPreviewHeight);}
- (void)layoutSubviews {
    [super layoutSubviews];
    FNPreviewLayout layout;
    if(!fnPreviewLayout(self.bounds.size.width,self.bounds.size.height,&layout))return;
    _covers.frame=previewRect(layout.covers);
    CGFloat extra=MAX(0,_requiredPlateHeight-layout.plate.height);
    layout.plate.y-=extra;
    layout.plate.height+=extra;
    _plate.frame=previewRect(layout.plate);
    [_plate updateWithCornerRadius:layout.plate.height*.5];
    CGFloat inset=MIN(4,CGRectGetWidth(_plate.bounds)*.1);
    _tabs.frame=CGRectInset(_plate.bounds,inset,0);
    [_tabs layoutIfNeeded];
    UIView *slot=_tabs.arrangedSubviews[_selectedIndex];
    CGRect target=[_tabs convertRect:slot.frame toView:_plate.contentView];
    _selectionPlate.frame=CGRectInset(target,MIN(3,CGRectGetWidth(target)*.1),4);
    _selectionPlate.layer.cornerRadius=MIN(CGRectGetWidth(_selectionPlate.bounds),CGRectGetHeight(_selectionPlate.bounds))*.5;
    _selectionPlate.layer.cornerCurve=kCACornerCurveContinuous;
}
- (void)reloadMaterial {
    [_plate updateWithCornerRadius:MAX(25,CGRectGetHeight(_plate.bounds)*.5)];
    [self refresh];
}
- (void)refresh {
    CGFloat material=FNPreviewGetDraft(self,YES);
    CGFloat intensity=FNPreviewGetDraft(self,NO);
    NSNumber *draftMode=objc_getAssociatedObject(self,&displayKey);
    FNGlassMode mode=draftMode?(FNGlassMode)draftMode.intValue:FNReadGlassMode();
    if((_materialView.effect!=nil)!=(material>0))_materialView.effect=material>0?_materialEffect:nil;
    _materialView.backgroundColor=[UIColor.systemBackgroundColor colorWithAlphaComponent:material/250.0];
    BOOL modern=NO;
#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if(@available(iOS 26.0,*))modern=[_materialEffect isKindOfClass:UIGlassEffect.class];
#endif
    NSValue *sizes=objc_getAssociatedObject(self,&sizesKey);
    CGSize points=sizes?sizes.CGSizeValue:CGSizeMake(22,11);
    BOOL showIcon=fnGlassShowsIcon(mode),showText=fnGlassShowsText(mode);
    UIFont *regular=[UIFont systemFontOfSize:points.height weight:UIFontWeightRegular];
    UIFont *bold=[UIFont systemFontOfSize:points.height weight:UIFontWeightSemibold];
    _requiredPlateHeight=showIcon && showText?points.width+ceil(bold.lineHeight)+14:0;
    _selectionPlate.hidden=!_showSelection || intensity<=0;
    _selectionPlate.backgroundColor=[UIColor.systemBlueColor colorWithAlphaComponent:intensity/500.0];
    for(NSUInteger i=0;i<_glyphs.count;i++){
        BOOL selected=_showSelection && i==_selectedIndex;
        UIButton *slot=(UIButton *)_tabs.arrangedSubviews[i];
        slot.selected=selected;
        if(_renderedIconSize!=points.width){
            NSString *symbol=fnGlassSymbolForSlot(i);
            _glyphHeights[i].constant=points.width;
            _glyphs[i].image=fnGlassGlyph(symbol,NO,points.width);
            _glyphs[i].highlightedImage=fnGlassGlyph(symbol,YES,points.width);
        }
        _glyphs[i].highlighted=selected;
        UIColor *ink=selected && intensity>0?UIColor.systemBlueColor:UIColor.labelColor;
        _glyphs[i].hidden=!showIcon;
        _captions[i].hidden=!showText;
        _glyphs[i].tintColor=ink;
        _captions[i].textColor=ink;
        _captions[i].font=selected?bold:regular;
        // The legacy scale helper treats slot 1 as the active sample.
        CGFloat scale=fnPreviewScale(1,selected,modern,intensity);
        _glyphs[i].transform=CGAffineTransformMakeScale(scale,scale);
        CGFloat textScale=mode==FNGlassTextOnly?scale:1;
        _captions[i].transform=CGAffineTransformMakeScale(textScale,textScale);
    }
    _renderedIconSize=points.width;
    [self setNeedsLayout];
}
@end
