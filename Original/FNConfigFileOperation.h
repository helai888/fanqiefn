#pragma once
#import <UIKit/UIKit.h>
@class NSURL, NSArray;
@interface FNConfigFileOperation : NSObject <UIDocumentPickerDelegate>
@property(nonatomic, weak) UIViewController *owner;
@property(nonatomic) BOOL importing;
@property(nonatomic, strong) NSURL *temporaryDirectory;
- (void)finish;
- (void)message:(NSString *)message;
- (void)restore:(NSURL *)url replace:(BOOL)replace;
- (void)offerRestore:(NSURL *)url;
- (void)readURL:(NSURL *)url;
- (void)documentPickerWasCancelled:(id)controller;
- (void)documentPicker:(id)controller didPickDocumentsAtURLs:(NSArray *)urls;
@end
