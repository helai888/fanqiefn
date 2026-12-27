#pragma once
#import "ItemRules.h"
static char fnItemKey;
static NSHashTable<UIView *> *fnItems(void){
    static NSHashTable *items;
    static dispatch_once_t once;
    dispatch_once(&once,^{items=[NSHashTable weakObjectsHashTable];});
    return items;
}
static void fnApplyItem(UIView *view,NSDictionary *state){
    NSDictionary *info=objc_getAssociatedObject(view,&fnItemKey);
    if(!info)return;
    NSString *key=info[@"key"];
    BOOL hide=key.length?[state[key] boolValue]:([state[FNTop] intValue] & (1<<[info[@"slot"] intValue]))!=0;
    BOOL desired=fnItemHidden([info[@"original"] boolValue],[state[@"master"] boolValue],hide);
    if(view.hidden!=desired)view.hidden=desired;
}
void FNUnbindItem(UIView *view){
    if(!view || !NSThread.isMainThread)return;
    NSDictionary *info=objc_getAssociatedObject(view,&fnItemKey);
    if(!info)return;
    [fnItems() removeObject:view];
    objc_setAssociatedObject(view,&fnItemKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    view.hidden=[info[@"original"] boolValue];
}
static BOOL fnAttach(UIView *view,NSString *key,NSInteger slot){
    if(!view || !NSThread.isMainThread)return NO;
    FNUnbindItem(view);
    objc_setAssociatedObject(view,&fnItemKey,@{@"key":key,@"slot":@(slot),@"original":@(view.hidden)},OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [fnItems() addObject:view];
    fnApplyItem(view,fnCurrent());
    return YES;
}
BOOL FNBindHiddenItem(UIView *view,NSString *key){
    if(![key hasPrefix:@"hide."] || !fnFlagDefaults()[key])return NO;
    return fnAttach(view,[key copy],0);
}
BOOL FNBindTopItem(UIView *view,NSInteger slot){
    return slot>=0 && slot<FNChoiceCount && fnAttach(view,@"",slot);
}
