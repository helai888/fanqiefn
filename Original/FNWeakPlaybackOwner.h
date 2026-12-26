#pragma once
#import <Foundation/Foundation.h>

@interface FNWeakPlaybackOwner : NSObject
@property(nonatomic, weak) id owner;
@end
