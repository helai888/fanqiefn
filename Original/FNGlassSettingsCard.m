#import "FNGlassSettingsCard.h"
#import "CardLayout.h"

@implementation FNGlassSettingsCard
- (instancetype)initWithControls:(NSArray<UIView *> *)controls {
    self=[super initWithFrame:CGRectZero];
    if(self){
        self.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
        self.layer.cornerRadius=12;
        self.clipsToBounds=YES;
        for(UIView *control in controls)[self addSubview:control];
    }
    return self;
}
- (CGFloat)arrangeWidth:(CGFloat)width apply:(BOOL)apply {
    FNCardLayout layout=fnCardBegin(width);
    for(UIView *control in self.subviews){
        FNCardRow row=FNCardMeasured;
        if([control conformsToProtocol:@protocol(FNCardTallControl)])row=FNCardTall;
        else if([control isKindOfClass:UISlider.class] ||
                [control isKindOfClass:UISegmentedControl.class])row=FNCardCompact;
        CGFloat height=0;
        if(row==FNCardMeasured)
            height=[control sizeThatFits:CGSizeMake(layout.width,CGFLOAT_MAX)].height;
        FNCardFrame frame=fnCardAppend(&layout,row,height);
        if(apply)control.frame=CGRectMake(frame.x,frame.y,frame.width,frame.height);
    }
    return fnCardHeight(layout);
}
- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(size.width,[self arrangeWidth:size.width apply:NO]);
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [self arrangeWidth:self.bounds.size.width apply:YES];
}
@end
