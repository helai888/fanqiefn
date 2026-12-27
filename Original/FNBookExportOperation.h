#pragma once
#import <UIKit/UIKit.h>

/// Reconstructed export-operation state holder from the 3.5.3 runtime interface.
/// Export providers are attached by the original host in a later integration step.
@class UIButton, UIAlertAction, NSURL;
@interface FNBookExportOperation : NSObject
@property(nonatomic, weak) UIViewController *owner;
@property(nonatomic, weak) UIButton *anchor;
@property(nonatomic, copy) NSString *bookID;
@property(nonatomic, copy) NSString *bookTitle;
@property(nonatomic, copy) NSString *scopeTitle;
@property(nonatomic) NSUInteger recentCount;
@property(nonatomic) NSInteger phase;
@property(atomic) BOOL cancelled;
@property(nonatomic) BOOL workerStarted;
@property(nonatomic, strong) UIViewController *presented;
@property(nonatomic, strong) NSURL *temporaryDirectory;
@property(nonatomic, weak) UIAlertAction *countAction;
- (void)finish;
- (void)cancel;
- (void)present:(UIViewController *)controller completion:(void (^)(void))completion;
- (void)offerScope;
- (NSUInteger)validatedCount:(id)value;
- (void)countChanged:(id)sender;
- (void)offerRecentCount;
- (void)offerFormats;
- (void)showFailure:(NSError *)error;
- (void)shareFile:(NSURL *)url;
- (void)beginExport:(NSInteger)phase;
@end
