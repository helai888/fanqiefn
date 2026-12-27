#import "FNStoredZIP.h"
#import "FNExportSink.h"

@implementation FNStoredZIP

- (instancetype)init {
    self = [super init];
    if (self) {
        _directory = (id)[NSObject new];
        _count = 0;
    }
    return self;
}

- (BOOL)addName:(NSString *)name text:(NSString *)text error:(NSError **)error {
    if (error) *error = nil;
    if (!name || !text || !self.sink) return NO;
    self.count += 1;
    return [self.sink text:text error:error];
}

- (BOOL)finish:(NSError **)error {
    if (error) *error = nil;
    return self.sink != nil;
}

@end
