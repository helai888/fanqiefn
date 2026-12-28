#import "FNConfigFileOperation.h"
#import "FNSettings.h"
#import "ConfigStore.h"
#import <objc/runtime.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static char operationKey, pendingKey, reviewKey, exportKey, controlsKey;
static void fnRefreshPage(UIViewController *page);
static NSString *const fnUndoKey=@"fanqiefn.replica.beforeRestore";
// All settings API calls are main-thread only. Invalidate external writes on that queue.
static NSDictionary *fnCachedSettings;
static NSDictionary *fnCurrent(void){
    NSUserDefaults *store=NSUserDefaults.standardUserDefaults;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:store queue:nil usingBlock:^(NSNotification *note){
            if(NSThread.isMainThread)fnCachedSettings=nil;
            else dispatch_async(dispatch_get_main_queue(),^{fnCachedSettings=nil;});
        }];
    });
    if(!fnCachedSettings)fnCachedSettings=[fnLocalSettings([store objectForKey:FNStorageKey]) copy];
    return fnCachedSettings;
}
// A background defaults notification may still be queued when the user confirms.
static NSDictionary *fnFreshSettings(void){
    fnCachedSettings=nil;
    return fnCurrent();
}
FNValues FNReadSettings(void){
    NSDictionary *state=fnCurrent();
    return fnEffectiveGlass(fnGlass(state),[state[@"master"] boolValue]);
}
FNGlassMode FNReadGlassMode(void){return fnGlassMode(fnCurrent());}
NSString *const FNNavigationSettingsDidChange=@"fanqiefn.replica.navigation.changed";
FNNavigationSettings FNReadNavigationSettings(void){return fnNavigation(fnCurrent());}
#import "BottomTabBinding.h"
#import "ItemBinding.h"
#import "FNLegacyGlassView.h"
NSString *const FNFloatingStyleDidChange=@"fanqiefn.replica.floating.changed";
UIView *FNMakeFloatingBackground(void){
    FNLegacyGlassView *plate=[[FNLegacyGlassView alloc] initWithFrame:CGRectZero];
    plate.userInteractionEnabled=NO;
    plate.accessibilityElementsHidden=YES;
    [plate updateWithCornerRadius:26];
    FNRefreshFloatingBackground(plate);
    return plate;
}
void FNRefreshFloatingBackground(UIView *background){
    if(![background isKindOfClass:FNLegacyGlassView.class])return;
    FNValues v=FNReadSettings();
    background.hidden=!v.enabled || ![fnCurrent()[@"glass.floating"] boolValue] || !v.material;
    ((FNLegacyGlassView *)background).contentView.backgroundColor=[UIColor.systemBackgroundColor colorWithAlphaComponent:v.material/250.0];
}
void FNTabSelectionFeedback(UITabBarController *host){
    if(!host || !NSThread.isMainThread)return;
    NSDictionary *state=objc_getAssociatedObject(host,&bottomBindingKey);
    if(!state || !fnSameTabList(host.viewControllers,state[@"last"]) || !FNReadSettings().enabled)return;
    if([fnCurrent()[@"glass.haptics"] boolValue])[[UISelectionFeedbackGenerator new] selectionChanged];
    if(!UIAccessibilityIsReduceMotionEnabled()){
        CATransition *transition=[CATransition animation];transition.type=kCATransitionFade;transition.duration=.18;
        [host.tabBar.layer addAnimation:transition forKey:@"fn.selection"];
    }
}
static void fnApplyConfig(UIViewController *page,NSDictionary *before,NSDictionary *next){
    FNValues old=fnGlass(before),v=fnGlass(next);
    fnCachedSettings=[next copy];
    [NSUserDefaults.standardUserDefaults setObject:next forKey:FNStorageKey];
    BOOL masterChanged=![before[@"master"] isEqual:next[@"master"]];
    BOOL previousGlass=old.enabled && [before[@"master"] boolValue];
    BOOL newGlass=v.enabled && [next[@"master"] boolValue];
    FNNavigationSettings previousNav=fnNavigation(before),newNav=fnNavigation(next);
    FNGlassMode mode=fnGlassMode(next);
    BOOL styleChanged=fnGlassMode(before)!=mode || ![before[@"glass.iconSize"] isEqual:next[@"glass.iconSize"]] ||
        ![before[@"glass.textSize"] isEqual:next[@"glass.textSize"]] || ![before[@"glass.floating"] isEqual:next[@"glass.floating"]];
    if(previousNav.bottomHidden!=newNav.bottomHidden || previousGlass!=newGlass || (newGlass && styleChanged))
        fnRefreshBottomTabs((unsigned)newNav.bottomHidden,newGlass,mode);
    for(UIView *item in fnItems().allObjects){
        NSDictionary *info=objc_getAssociatedObject(item,&fnItemKey);
        NSString *key=info[@"key"];
        if(masterChanged || (key.length?![before[key] isEqual:next[key]]:
            ((previousNav.topHidden^newNav.topHidden)&(1<<[info[@"slot"] intValue]))))fnApplyItem(item,next);
    }
    fnRefreshPage(page);
    NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
    if(previousGlass!=newGlass || old.material!=v.material || ![before[@"glass.floating"] isEqual:next[@"glass.floating"]])
        [center postNotificationName:FNFloatingStyleDidChange object:nil];
    if(masterChanged || old.enabled!=v.enabled || old.material!=v.material)
        [center postNotificationName:@"FNPurify.homeGlassMaterial.changed" object:nil];
    if(masterChanged || old.enabled!=v.enabled || old.selection!=v.selection)
        [center postNotificationName:@"FNPurify.homeGlassSelection.changed" object:nil];
    if(!fnSameNavigation(previousNav,newNav))
        [center postNotificationName:FNNavigationSettingsDidChange object:nil];
}
static BOOL fnCommit(UIViewController *page,NSDictionary *patch,BOOL replace){
    NSDictionary *before=fnFreshSettings(),*next=fnCombined(before,patch,replace);
    if(!next)return NO;
    fnApplyConfig(page,before,next);
    return YES;
}
static void fnCleanup(FNConfigFileOperation *op){
    // Delete only the UUID directory created here, never a picked URL or a caller's property.
    NSURL *dir=objc_getAssociatedObject(op,&exportKey);
    if(dir)[NSFileManager.defaultManager removeItemAtURL:dir error:NULL];
    objc_setAssociatedObject(op,&exportKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void fnKeep(FNConfigFileOperation *op,id data){
    objc_setAssociatedObject(op,&pendingKey,data,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void fnAfterPicker(UIViewController *picker,void (^action)(void)){
    id<UIViewControllerTransitionCoordinator> t=picker.transitionCoordinator;
    if(t && [t animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context){action();}])return;
    dispatch_async(dispatch_get_main_queue(),action);
}
static NSString *fnHiddenSummary(NSArray<NSString *> *labels,int mask){
    NSMutableArray<NSString *> *hidden=[NSMutableArray array];
    for(NSUInteger i=0;i<labels.count;i++)if(mask & (1u<<i))[hidden addObject:labels[i]];
    return hidden.count?[hidden componentsJoinedByString:@"、"]:@"无";
}
static NSString *fnRestoreSummary(NSString *mode,NSDictionary *before,NSDictionary *result){
    if(!result)return [mode stringByAppendingString:@"：启动页与隐藏项冲突"];
    return [NSString stringWithFormat:@"%@（%lu 项变化）：顶部隐藏 %@；底部隐藏 %@；启动页 %@；底栏 %@%@\n图标 %@ pt，文字 %@ pt，悬浮%@，触觉%@",mode,
        (unsigned long)fnChangedSettingsCount(before,result),
        fnHiddenSummary(fnTopLabels(),[result[FNTop] intValue]),
        fnHiddenSummary(fnBottomLabels(),[result[FNBottom] intValue]),
        fnLaunchLabel([result[FNStart] unsignedIntegerValue]),
        fnGlassModeNames()[fnGlassMode(result)],
        [result[@"master"] boolValue]?@"":@"（总开关关闭，仅保存）",
        result[@"glass.iconSize"],result[@"glass.textSize"],
        [result[@"glass.floating"] boolValue]?@"开":@"关",
        [result[@"glass.haptics"] boolValue]?@"开":@"关"];
}
@implementation FNConfigFileOperation
- (void)dealloc {fnCleanup(self);}
- (void)finish {
    fnKeep(self,nil);
    objc_setAssociatedObject(self,&reviewKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    fnCleanup(self);
    self.temporaryDirectory=nil;
    self.importing=NO;
}
- (void)message:(NSString *)message {
    UIViewController *page=self.owner;
    if(!page.viewIfLoaded.window)return;
    if(page.presentedViewController){
        UIViewController *alert=page.presentedViewController;
        if(alert.isBeingDismissed){
            [alert dismissViewControllerAnimated:YES completion:^{[self message:message];}];
        }
        return;
    }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"配置备份" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [page presentViewController:a animated:YES completion:nil];
}
- (void)restore:(NSURL *)url replace:(BOOL)replace {
    // Apply precisely the bytes reviewed in the confirmation dialog.
    NSArray *pending=objc_getAssociatedObject(self,&pendingKey);
    NSDictionary *patch=[pending.firstObject isEqual:url]?fnParse(pending.lastObject):nil;
    NSDictionary *reviewed=objc_getAssociatedObject(self,&reviewKey),*current=fnFreshSettings();
    [self finish];
    if(!patch || !reviewed){[self message:@"备份已失效，设置保持不变。"];return;}
    if(![current isEqualToDictionary:reviewed]){
        [self message:@"设置在确认期间已变化。请重新选择备份并核对预览；本次未恢复。"];
        return;
    }
    NSDictionary *next=fnReviewedRestore(current,reviewed,patch,replace);
    if(!next){
        [self message:@"默认启动页与隐藏项冲突，已保留原配置。请先调整启动页。"];
        return;
    }
    if(![current isEqual:next])[NSUserDefaults.standardUserDefaults setObject:current forKey:fnUndoKey];
    fnApplyConfig(self.owner,current,next);
    [self message:replace?@"已覆盖复刻版设置。":@"已合并复刻版设置。"];
}
- (void)offerRestore:(NSURL *)url {
    NSArray *pending=objc_getAssociatedObject(self,&pendingKey);
    NSDictionary *patch=fnParse(pending.lastObject);
    if(!patch || !self.owner.viewIfLoaded.window || self.owner.presentedViewController){[self finish];return;}
    NSMutableArray *lines=[NSMutableArray array];
    [lines addObject:[NSString stringWithFormat:@"备份包含 %lu 个设置值。",(unsigned long)patch.count]];
    if(patch[@"master"])[lines addObject:[patch[@"master"] boolValue]?@"插件总开关：开启":@"插件总开关：关闭"];
    if(patch[@"enabled"])[lines addObject:[patch[@"enabled"] boolValue]?@"液态玻璃：开启":@"液态玻璃：关闭"];
    if(patch[@"material"])[lines addObject:[NSString stringWithFormat:@"材质：%@%%",patch[@"material"]]];
    if(patch[@"selection"])[lines addObject:[NSString stringWithFormat:@"选中效果：%@%%",patch[@"selection"]]];
    NSDictionary *current=fnFreshSettings();
    objc_setAssociatedObject(self,&reviewKey,current,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSDictionary *merged=fnCombined(current,patch,NO),*replaced=fnCombined(current,patch,YES);
    [lines addObject:@"\n预览仅显示部分设置。两种方式都会写入备份中的所有设置，包括未展示的开关。备份中未包含的设置，合并时保留当前值，覆盖时恢复默认值。"];
    [lines addObject:fnRestoreSummary(@"合并后",current,merged)];
    [lines addObject:fnRestoreSummary(@"覆盖后",current,replaced)];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"恢复配置" message:[lines componentsJoinedByString:@"\n"] preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction *mergeAction=[UIAlertAction actionWithTitle:@"合并" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self restore:url replace:NO];}];
    mergeAction.enabled=merged!=nil;
    UIAlertAction *replaceAction=[UIAlertAction actionWithTitle:@"覆盖" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self restore:url replace:YES];}];
    replaceAction.enabled=replaced!=nil;
    [a addAction:mergeAction];
    [a addAction:replaceAction];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x){[self finish];}]];
    [self.owner presentViewController:a animated:YES completion:nil];
}
- (void)readURL:(NSURL *)url {
    if(!url.isFileURL){[self finish];[self message:@"请选择本地备份文件。"] ;return;}
    self.importing=YES;
    NSObject *ticket=[NSObject new];
    fnKeep(self,ticket);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSNumber *regular=nil;
        NSData *data=nil;
        NSError *error=nil;
        if([url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:NULL] && regular.boolValue){
            NSFileHandle *file=[NSFileHandle fileHandleForReadingFromURL:url error:&error];
            NSMutableData *buffer=[NSMutableData data];
            while(file && !error && buffer.length<=FNMaxBackup){
                NSData *part=[file readDataUpToLength:FNMaxBackup+1-buffer.length error:&error];
                if(!part.length)break;
                [buffer appendData:part];
            }
            data=[buffer copy];
            [file closeAndReturnError:NULL];
        }
        BOOL original=fnOriginalFile(data);
        BOOL ok=!error && fnParse(data)!=nil;
        dispatch_async(dispatch_get_main_queue(),^{
            if(objc_getAssociatedObject(self,&pendingKey)!=ticket)return;
            if(!ok){
                [self finish];
                [self message:original?@"识别到 FQCF 文件。当前仅支持复刻版 JSON，原有设置保持不变。":@"请选择 64 KB 以内的复刻版 JSON 备份。设置保持不变。"];
                return;
            }
            fnKeep(self,@[url,data]);
            [self offerRestore:url];
        });
    });
}
- (void)documentPickerWasCancelled:(id)controller {[self finish];}
- (void)documentPicker:(id)controller didPickDocumentsAtURLs:(NSArray *)urls {
    BOOL importing=self.importing;
    NSURL *selected=urls.firstObject;
    fnAfterPicker(controller,^{
        if(![selected isKindOfClass:NSURL.class]){[self finish];return;}
        if(importing)[self readURL:selected];
        else {[self finish];[self message:@"已导出配置。"] ;}
    });
}
@end

static void fnPick(UIViewController *page,BOOL importing){
    if(!page || page.presentedViewController)return;
    FNConfigFileOperation *op=objc_getAssociatedObject(page,&operationKey);
    if(op.importing)return;
    [op finish];
    op=[FNConfigFileOperation new];
    op.owner=page;
    op.importing=importing;
    objc_setAssociatedObject(page,&operationKey,op,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIDocumentPickerViewController *picker;
    if(importing){
        UTType *fq=[UTType typeWithFilenameExtension:@"fqcfg"];
        picker=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:(fq?@[UTTypeJSON,fq]:@[UTTypeJSON]) asCopy:YES];
    }else{
        NSURL *dir=[NSFileManager.defaultManager.temporaryDirectory URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
        if(![NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:NO attributes:nil error:NULL]){
            [op message:@"创建临时目录失败。"] ;return;
        }
        objc_setAssociatedObject(op,&exportKey,dir,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        op.temporaryDirectory=dir;
        NSURL *url=[dir URLByAppendingPathComponent:@"番茄净化-复刻版.json"];
        if(![fnExport(fnFreshSettings()) writeToURL:url options:NSDataWritingAtomic error:NULL]){
            [op finish];[op message:@"备份写入失败。"] ;return;
        }
        picker=[[UIDocumentPickerViewController alloc] initForExportingURLs:@[url] asCopy:YES];
    }
    picker.delegate=op;
    picker.allowsMultipleSelection=NO;
    [page presentViewController:picker animated:YES completion:nil];
}
static void fnUndoRestore(UIViewController *page){
    NSDictionary *snapshot=fnValidated([NSUserDefaults.standardUserDefaults objectForKey:fnUndoKey],NO);
    NSDictionary *before=fnFreshSettings();
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"撤销上次恢复" message:snapshot?@"将恢复到上次导入前的设置，之后的更改也会被撤销。":@"暂无有效的导入前快照。" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak UIViewController *weakPage=page;
    if(snapshot)[alert addAction:[UIAlertAction actionWithTitle:@"撤销" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
        NSUserDefaults *store=NSUserDefaults.standardUserDefaults;
        if(![before isEqual:fnFreshSettings()] || ![snapshot isEqual:[store objectForKey:fnUndoKey]]){
            FNConfigFileOperation *op=[FNConfigFileOperation new];op.owner=weakPage;
            [op message:@"设置已变化，请重新确认撤销。"];return;
        }
        if(fnCommit(weakPage,snapshot,YES))[store removeObjectForKey:fnUndoKey];
    }]];
    [page presentViewController:alert animated:YES completion:nil];
}
#import "SettingsUI.h"
