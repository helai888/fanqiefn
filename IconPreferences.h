#pragma once
#import "PreferenceRules.h"
#ifndef FG_PORTABLE
#import <Foundation/Foundation.h>
#endif
static NSString *const FGKey = @"local.fq.glassicons.preferences.v1";
static int option(NSDictionary *prefs,NSString *key,int count,int def){
    id v=prefs[key];
    return [v isKindOfClass:NSNumber.class]?fgPreferenceIndex([v doubleValue],count,def):def;
}
static int modeOf(NSDictionary *prefs){return option(prefs,@"mode",4,FGBoth);}
static int sizeOf(NSDictionary *prefs){return option(prefs,@"size",3,1);}
static NSString *slot(NSDictionary *tab,BOOL on){return [tab[@"id"] stringByAppendingString:on?@".selected":@".normal"];}
// A cold start may reach settings before the tab controller is on screen.
// A named preset is a secondary lookup; concrete item IDs always win.
static NSString *nameSlot(NSString *name,BOOL on){
    return [NSString stringWithFormat:@"title.%@.%@",name,on?@"selected":@"normal"];
}
static id fgCheckedChoice(id value){
    BOOL image=[value isKindOfClass:NSData.class];
    if(!image && ![value isKindOfClass:NSString.class])return nil;
    return fgChoiceLength([value length],image)?value:nil;
}
static id imageChoice(NSDictionary *prefs,NSDictionary *tab,BOOL on){
    return fgCheckedChoice(prefs[slot(tab,on)])?:fgCheckedChoice(prefs[nameSlot(tab[@"title"],on)]);
}
static void fgSetIcon(NSMutableDictionary *draft,NSString *key,id value){
    if(!fgCheckedChoice(value))return;
    draft[key]=value;
    draft[@"mode"]=@(fgModeAfterChoice(modeOf(draft)));
}
// Preserve unrelated entries and the empty reset state. No writes on load.
static NSDictionary *fgSnapshot(NSDictionary *raw){
    if(!raw)return @{};
    NSMutableDictionary *out=[raw mutableCopy];
    if(raw[@"mode"])out[@"mode"]=@(modeOf(raw));
    if(raw[@"size"])out[@"size"]=@(sizeOf(raw));
    for(NSString *key in raw){
        if(([key hasSuffix:@".normal"] || [key hasSuffix:@".selected"]) && !fgCheckedChoice(raw[key]))
            [out removeObjectForKey:key];
    }
    return [out copy];
}
static NSDictionary *fgLoadIcons(NSUserDefaults *store){
    return fgSnapshot([store dictionaryForKey:FGKey]);
}
static NSDictionary *fgSaveIcons(NSUserDefaults *store,NSDictionary *draft){
    NSDictionary *snapshot=fgSnapshot(draft);
    [store setObject:snapshot forKey:FGKey];
    return snapshot;
}
