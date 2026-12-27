#import "FNBookExportRowHelper.h"

@implementation FNBookExportRowHelper

- (void)restoreLabels {
    // The original helper restores labels after the export row is reused.
    // The concrete cell labels are connected by the host controller.
}

- (void)tap {
    [self restoreLabels];
    [(id)self.button sendActionsForControlEvents:UIControlEventTouchUpInside];
}

@end
