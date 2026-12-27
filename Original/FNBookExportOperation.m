#import "FNBookExportOperation.h"

@implementation FNBookExportOperation

- (instancetype)init {
    self = [super init];
    if (self) {
        _phase = 0;
        _recentCount = 0;
        _cancelled = NO;
        _workerStarted = NO;
    }
    return self;
}

- (void)finish {
    self.workerStarted = NO;
    self.presented = nil;
    self.countAction = nil;
    self.temporaryDirectory = nil;
    self.phase = 0;
}

- (void)cancel {
    self.cancelled = YES;
    [self finish];
}

- (void)present:(UIViewController *)controller completion:(void (^)(void))completion {
    if (self.cancelled || !controller) {
        if (completion) completion();
        return;
    }
    UIViewController *owner = self.owner;
    if (!owner) {
        if (completion) completion();
        return;
    }
    self.presented = controller;
    [owner presentViewController:controller animated:YES completion:completion];
}

- (void)offerScope {
    if (self.cancelled) return;
    self.phase = 1;
}

- (NSUInteger)validatedCount:(id)value {
    return value ? 1 : 0;
}

- (void)countChanged:(id)sender {
    self.recentCount = [self validatedCount:sender];
}

- (void)offerRecentCount {
    if (self.cancelled) return;
    self.phase = 2;
}

- (void)offerFormats {
    if (self.cancelled) return;
    self.phase = 3;
}

- (void)showFailure:(NSError *)error {
    (void)error;
    self.workerStarted = NO;
}

- (void)shareFile:(NSURL *)url {
    if (self.cancelled || !url) return;
    self.presented = nil;
    self.phase = 4;
}

- (void)beginExport:(NSInteger)phase {
    if (self.cancelled || self.workerStarted) return;
    self.phase = phase;
    self.workerStarted = YES;
}

- (void)presentationControllerDidDismiss:(id)presentationController {
    (void)presentationController;
    [self finish];
}

- (void)popoverPresentationControllerDidDismissPopover:(id)popoverPresentationController {
    (void)popoverPresentationController;
    [self finish];
}

@end
