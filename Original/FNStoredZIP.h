#pragma once
#import <UIKit/UIKit.h>
@class FNExportSink, NSMutableData, NSString, NSError;
@interface FNStoredZIP : NSObject
@property(nonatomic, strong) FNExportSink *sink;
@property(nonatomic, strong) NSMutableData *directory;
@property(nonatomic) NSUInteger count;
- (instancetype)init;
- (BOOL)addName:(NSString *)name text:(NSString *)text error:(NSError **)error;
- (BOOL)finish:(NSError **)error;
@end
