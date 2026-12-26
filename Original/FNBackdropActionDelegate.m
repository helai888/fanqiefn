#import "FNBackdropActionDelegate.h"
@implementation FNBackdropActionDelegate
- (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)key {
    return (id<CAAction>)[NSNull null];
}
@end
