#import "FNBookEndFooter.h"
#import "FooterRules.h"

@implementation FNBookEndFooter
- (instancetype)init {
    self=[super init];
    if(self){
        _spacerView=[[UIView alloc] initWithFrame:CGRectZero];
        _spacerView.backgroundColor=UIColor.clearColor;
        _spacerView.userInteractionEnabled=NO;
        _spacerView.accessibilityElementsHidden=YES;
    }
    return self;
}
- (UIView *)view {return self.spacerView;}
- (void)setPadding:(CGFloat)value {
    _padding=fnFooterExtent(value);
    CGRect frame=_spacerView.frame;
    frame.size.height=_padding;
    _spacerView.frame=frame;
}
- (CGSize)calculateViewSizeWithMaxWidth:(CGFloat)width {
    return CGSizeMake(fnFooterExtent(width),self.padding);
}
// Provisional neutral defaults; the metadata confirms only object return types.
- (NSNumber *)topMargin {return @0;}
- (NSNumber *)bottomMargin {return @0;}
- (BOOL)needTopLine {return NO;}
- (BOOL)needBottomLine {return NO;}
- (NSNumber *)topLineHeight {return @0;}
- (NSNumber *)topLineMargin {return @0;}
- (UIColor *)topLineColor {return UIColor.clearColor;}
@end
