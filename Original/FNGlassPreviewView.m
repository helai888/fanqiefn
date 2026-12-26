#import "FNGlassPreviewView.h"
#import "PreviewLayout.h"
#import "FNLegacyGlassView.h"

static CGRect previewRect(FNCardFrame f){return CGRectMake(f.x,f.y,f.width,f.height);}

@implementation FNGlassPreviewView {
    UIView *_plate;
    UIStackView *_covers;
    UIStackView *_tabs;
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
    _tabs=[[UIStackView alloc] initWithFrame:CGRectZero];
    _tabs.distribution=UIStackViewDistributionFillEqually;
    for(NSString *title in @[@"书城",@"书架",@"我的"]){
        UILabel *label=[[UILabel alloc] initWithFrame:CGRectZero];
        label.text=title;label.textAlignment=NSTextAlignmentCenter;
        [_tabs addArrangedSubview:label];
    }
    [plate.contentView addSubview:_tabs];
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
    _tabs.frame=_plate.bounds;
    [(FNLegacyGlassView *)_plate updateWithCornerRadius:layout.plate.height*.5];
    [self refresh];
}
- (void)reloadMaterial {
    [(FNLegacyGlassView *)_plate updateWithCornerRadius:25];
    [self refresh];
}
- (void)refresh {
    BOOL modern=NO;
    if(@available(iOS 26.0,*))modern=YES;
    int i=0;
    for(UILabel *label in _tabs.arrangedSubviews){
        label.font=[UIFont systemFontOfSize:15];
        label.textColor=i==1?UIColor.systemBlueColor:UIColor.labelColor;
        CGFloat scale=fnPreviewScale(i,_showSelection,modern,100); // provisional intensity
        label.transform=CGAffineTransformMakeScale(scale,scale);
        i++;
    }
}
@end
