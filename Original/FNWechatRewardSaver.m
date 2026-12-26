#import "FNWechatRewardSaver.h"

@implementation FNWechatRewardSaver
- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error contextInfo:(void *)context {
    // Do not retain the image, dereference an external context or request permissions.
    BOOL success=error==nil && image!=nil;
    dispatch_async(dispatch_get_main_queue(),^{
        UIViewController *page=self.presenter;
        self.presenter=nil;
        if(!page.viewIfLoaded.window || page.isBeingDismissed || page.presentedViewController)return;
        UIAlertController *notice=[UIAlertController alertControllerWithTitle:success?@"图片已保存":@"图片保存失败"
            message:success?nil:@"请检查照片访问权限及可用空间后重试。" preferredStyle:UIAlertControllerStyleAlert];
        [notice addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [page presentViewController:notice animated:YES completion:nil];
    });
}
@end
