#pragma once
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "ConfigRules.h"
#import "NavigationChoices.h"
#import "SettingsCatalog.h"
#include <string.h>
// Internal implementation shared with the Foundation regression test.
static NSString *const FNStorageKey=@"fanqiefn.replica.settings.v1";
static NSString *const FNFormat=@"fanqiefn.replica/v1";
static NSDictionary *fnDictionary(FNValues v){
    return @{@"enabled":(v.enabled ? @YES : @NO),@"material":@(v.material),@"selection":@(v.selection)};
}
static unsigned fnDecode(id obj,FNValues *patch){
    if(![obj isKindOfClass:NSDictionary.class])return 0;
    unsigned mask=0;
    FNValues v=fnDefaults();
    for(NSString *key in obj){
        NSNumber *n=[obj objectForKey:key];
        if(![n isKindOfClass:NSNumber.class])return 0;
        BOOL boolean=CFGetTypeID((__bridge CFTypeRef)n)==CFBooleanGetTypeID();
        if([key isEqualToString:@"enabled"] && boolean){mask|=FNEnable;v.enabled=n.boolValue;}
        else if(!boolean && fnPercent(n.doubleValue)){
            if([key isEqualToString:@"material"]){mask|=FNMaterial;v.material=n.intValue;}
            else if([key isEqualToString:@"selection"]){mask|=FNSelection;v.selection=n.intValue;}
            else return 0;
        }else return 0;
    }
    *patch=v;
    return mask;
}
static NSString *const FNFormat2=@"fanqiefn.replica/v2";
static NSString *const FNFormat3=@"fanqiefn.replica/v3", *const FNFormat4=@"fanqiefn.replica/v4";
static NSString *const FNGlassModeKey=@"glass.displayMode";
static NSString *const FNFormat5=@"fanqiefn.replica/v5";
static NSDictionary *fnStyleDefaults(void){
    return @{@"glass.iconSize":@22,@"glass.textSize":@11,@"glass.haptics":@NO,@"glass.floating":@NO};
}
static FNGlassMode fnGlassMode(NSDictionary *state){return [state[FNGlassModeKey] intValue];}
static NSArray<NSString *> *fnGlassModeNames(void){return @[@"图标＋文字",@"仅图标",@"仅文字"];}
static NSString *const FNTop=@"nav.topHidden", *const FNBottom=@"nav.bottomHidden", *const FNStart=@"nav.start";
static BOOL fnNavigationField(NSString *key){
    return [key isEqual:FNTop] || [key isEqual:FNBottom] || [key isEqual:FNStart];
}
static NSDictionary *fnBase(void){
    NSMutableDictionary *d=[fnFlagDefaults() mutableCopy];
    [d addEntriesFromDictionary:fnDictionary(fnDefaults())];
    d[FNTop]=@0; d[FNBottom]=@0; d[FNStart]=@0;
    d[FNGlassModeKey]=@(FNGlassTextAndIcon);
    [d addEntriesFromDictionary:fnStyleDefaults()];
    return d;
}
static NSDictionary *fnValidated(id values,BOOL legacy){
    if(![values isKindOfClass:NSDictionary.class] || ![values count])return nil;
    NSDictionary *defaults=fnFlagDefaults();
    for(NSString *k in values){
        if(![k isKindOfClass:NSString.class])return nil;
        id n=[values objectForKey:k];
        if(!legacy && [k isEqual:FNGlassModeKey]){
            if(![n isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)n)==CFBooleanGetTypeID() ||
               !fnGlassModeValid([n doubleValue]))return nil;
        }else if(!legacy && fnNavigationField(k)){
            if(![n isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)n)==CFBooleanGetTypeID() ||
               !fnChoiceNumber([n doubleValue],[k isEqual:FNStart]?FNChoiceCount:FNAllHidden-1))return nil;
        }else if(!legacy && ([k isEqual:@"glass.iconSize"] || [k isEqual:@"glass.textSize"])){
            BOOL icon=[k isEqual:@"glass.iconSize"];
            if(![n isKindOfClass:NSNumber.class] || [n doubleValue]<(icon?16:9) ||
                !fnChoiceNumber([n doubleValue],icon?30:15))return nil;
        }else if(!legacy && (defaults[k] || [k isEqual:@"glass.haptics"] || [k isEqual:@"glass.floating"])){
            if(![n isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)n)!=CFBooleanGetTypeID())return nil;
        }else{
            FNValues temp;
            if(!fnDecode(@{k:n},&temp))return nil;
        }
    }
    if(!fnValidChoices([values[FNTop] intValue],[values[FNBottom] intValue],[values[FNStart] intValue]))return nil;
    return values;
}
static NSDictionary *fnCombined(NSDictionary *current,NSDictionary *patch,BOOL replace){
    NSMutableDictionary *next=[fnBase() mutableCopy];
    if(!replace && current)[next addEntriesFromDictionary:current];
    if(patch && !fnValidated(patch,NO))return nil;
    if(patch)[next addEntriesFromDictionary:patch];
    if(!fnValidated(next,NO))return nil;
    return [next copy];
}
// Recover only local preferences. Imports and writes still require a valid patch.
static NSDictionary *fnLocalSettings(id raw){
    if(![raw isKindOfClass:NSDictionary.class])return fnBase();
    NSDictionary *saved=raw;
    NSDictionary *valid=fnCombined(nil,saved,YES);
    if(valid)return valid;
    NSMutableDictionary *result=[fnBase() mutableCopy];
    for(NSString *key in saved){
        if(![key isKindOfClass:NSString.class] || !result[key])continue;
        id value=saved[key];
        if(fnValidated(@{key:value},NO))result[key]=value;
    }
    // Preserve the hidden tabs when the saved launch target is no longer visible.
    if(!fnValidChoices([result[FNTop] intValue],[result[FNBottom] intValue],[result[FNStart] intValue]))
        result[FNStart]=@0;
    return [result copy];
}
// Empty means no changes. A nil result means a concurrent edit conflicts.
static NSDictionary *fnGlassDraftPatch(NSDictionary *initial,NSDictionary *current,NSDictionary *draft){
    NSMutableDictionary *patch=[NSMutableDictionary dictionary];
    for(NSString *key in [@[@"material",@"selection",FNGlassModeKey] arrayByAddingObjectsFromArray:fnStyleDefaults().allKeys]){
        id value=draft[key];
        if(!value || [value isEqual:initial[key]] || [value isEqual:current[key]])continue;
        if(![current[key] isEqual:initial[key]])return nil;
        patch[key]=value;
    }
    return [patch copy];
}
static NSUInteger fnChangedSettingsCount(NSDictionary *before,NSDictionary *after){
    NSUInteger count=0;
    for(NSString *key in after)if(![before[key] isEqual:after[key]])count++;
    return count;
}
// A restore confirmation applies only to the state and patch the user saw.
static NSDictionary *fnReviewedRestore(NSDictionary *current,NSDictionary *reviewed,NSDictionary *patch,BOOL replace){
    if(!patch || ![current isEqualToDictionary:reviewed])return nil;
    return fnCombined(current,patch,replace);
}
static FNNavigationSettings fnNavigation(NSDictionary *state){
    FNNavigationSettings saved={[state[FNTop] intValue],[state[FNBottom] intValue],[state[FNStart] intValue]};
    return fnEffectiveNavigation(saved,[state[@"master"] boolValue]);
}
static FNValues fnGlass(NSDictionary *state){
    return (FNValues){[state[@"enabled"] boolValue],[state[@"material"] intValue],[state[@"selection"] intValue]};
}
static BOOL fnOriginalFile(NSData *data){
    return data.length>=4 && memcmp(data.bytes,"FQCF",4)==0;
}
static NSData *fnExport(NSDictionary *values){
    if(!fnValidated(values,NO))return nil;
    return [NSJSONSerialization dataWithJSONObject:@{@"format":FNFormat5,@"values":values}
        options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
}
static NSDictionary *fnParse(NSData *data){
    if(!data.length || data.length>FNMaxBackup || fnOriginalFile(data))return nil;
    NSDictionary *root=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if(![root isKindOfClass:NSDictionary.class] || root.count!=2)return nil;
    BOOL legacy=[FNFormat isEqual:root[@"format"]];
    BOOL v2=[FNFormat2 isEqual:root[@"format"]];
    BOOL v4=[FNFormat4 isEqual:root[@"format"]];
    BOOL v5=[FNFormat5 isEqual:root[@"format"]];
    if(!legacy && !v2 && !v4 && !v5 && ![FNFormat3 isEqual:root[@"format"]])return nil;
    id values=root[@"values"];
    if([values isKindOfClass:NSDictionary.class]){
        if(!v5)for(NSString *key in fnStyleDefaults())if([values objectForKey:key])return nil;
        if(!v4 && !v5 && [values objectForKey:FNGlassModeKey])return nil;
        if(v2)for(NSString *k in values)if(fnNavigationField(k))return nil;
    }
    return fnValidated(values,legacy);
}
