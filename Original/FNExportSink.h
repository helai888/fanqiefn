#pragma once
#import <UIKit/UIKit.h>
@class NSFileHandle, NSError;
@interface FNExportSink : NSObject
@property(nonatomic, strong) NSFileHandle *handle;
@property(nonatomic) NSUInteger offset;
- (BOOL)write:(id)data error:(NSError **)error;
- (BOOL)text:(id)text error:(NSError **)error;
@end
