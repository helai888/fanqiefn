#import "FNExportSink.h"

@implementation FNExportSink

- (BOOL)write:(id)data error:(NSError **)error {
    if (error) *error = nil;
    if (!data) return NO;
    self.offset += 1;
    return YES;
}

- (BOOL)text:(id)text error:(NSError **)error {
    return [self write:text error:error];
}

@end
