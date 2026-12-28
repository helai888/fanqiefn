#pragma once
#import <UIKit/UIKit.h>
#import "ConfigRules.h"
#import "SettingsCatalog.h"

// SF Symbols from the supplied dev13 defaultSymbol / symbol / art (see GlassArtwork.md).
// Slot identity is supplied by the binding, never inferred from a visible index.
static inline NSString *fnGlassSymbolForSlot(NSInteger slot){
    switch(slot){
        case 0:return @"book";
        case 1:return @"play.rectangle";
        case 2:return @"gift";
        case 3:return @"books.vertical";
        case 4:return @"person";
        default:return nil;
    }
}
static inline UIImage *fnGlassGlyph(NSString *name,BOOL selected,CGFloat points){
    if(!name.length)return nil;
    UIImageSymbolConfiguration *cfg=[UIImageSymbolConfiguration configurationWithPointSize:points
        weight:(selected?UIImageSymbolWeightSemibold:UIImageSymbolWeightRegular)];
    UIImage *image=nil;
    if(selected)image=[UIImage systemImageNamed:[name stringByAppendingString:@".fill"] withConfiguration:cfg];
    if(!image)image=[UIImage systemImageNamed:name withConfiguration:cfg];
    if(!image)image=[UIImage systemImageNamed:@"circle" withConfiguration:cfg];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

// A binding owns only the fields it installed. Preserve subsequent host edits.
static inline void fnRestoreGlassImages(NSMutableDictionary *state){
    for(NSDictionary *record in state[@"glassItems"]){
        UITabBarItem *item=record[@"item"];
        if(record[@"insets"] && UIEdgeInsetsEqualToEdgeInsets(item.imageInsets,[record[@"appliedInsets"] UIEdgeInsetsValue]))
            item.imageInsets=[record[@"insets"] UIEdgeInsetsValue];
        if(record[@"offset"] && UIOffsetEqualToOffset(item.titlePositionAdjustment,[record[@"appliedOffset"] UIOffsetValue]))
            item.titlePositionAdjustment=[record[@"offset"] UIOffsetValue];
        for(NSNumber *key in record[@"fonts"]){
            UIControlState control=key.unsignedIntegerValue;
            NSDictionary *attributes=[item titleTextAttributesForState:control];
            NSArray *pair=record[@"fonts"][key];
            if(![attributes[NSFontAttributeName] isEqual:pair[1]])continue;
            NSMutableDictionary *restored=[attributes mutableCopy];
            if(pair[0]==NSNull.null)[restored removeObjectForKey:NSFontAttributeName];
            else restored[NSFontAttributeName]=pair[0];
            [item setTitleTextAttributes:restored.count?restored:nil forState:control];
        }
        if(record[@"appliedImage"] && ((id)item.image?:NSNull.null)==record[@"appliedImage"])
            item.image=record[@"image"]==NSNull.null?nil:record[@"image"];
        if(record[@"appliedSelected"] && ((id)item.selectedImage?:NSNull.null)==record[@"appliedSelected"])
            item.selectedImage=record[@"selected"]==NSNull.null?nil:record[@"selected"];
        if(record[@"appliedTitle"] && [((id)item.title?:NSNull.null) isEqual:record[@"appliedTitle"]])
            item.title=record[@"title"]==NSNull.null?nil:record[@"title"];
        if(record[@"appliedLabel"] && [item.accessibilityLabel isEqual:record[@"appliedLabel"]])
            item.accessibilityLabel=record[@"label"]==NSNull.null?nil:record[@"label"];
    }
    [state removeObjectForKey:@"glassItems"];
    [state removeObjectForKey:@"glassMode"];
}
static inline void fnApplyGlassImages(NSMutableDictionary *state,BOOL enabled,FNGlassMode mode,NSDictionary *settings){
    if(!enabled){fnRestoreGlassImages(state);return;}
    CGFloat points=[settings[@"glass.iconSize"] doubleValue],text=[settings[@"glass.textSize"] doubleValue];
    NSArray *signature=@[@(mode),@(points),@(text)];
    if([state[@"glassMode"] isEqual:signature])return;
    fnRestoreGlassImages(state);
    NSArray<UIViewController *> *pages=state[@"baseline"];
    NSArray<NSNumber *> *slots=state[@"slots"];
    NSMutableArray *records=[NSMutableArray array];
    NSMutableArray *items=[NSMutableArray arrayWithCapacity:pages.count];
    NSCountedSet *uses=[NSCountedSet set];
    for(UIViewController *page in pages){
        UITabBarItem *item=page.tabBarItem;
        [items addObject:(id)item?:NSNull.null];
        if(item)[uses addObject:item];
    }
    for(NSUInteger i=0;i<items.count && i<slots.count;i++){
        NSString *name=fnGlassSymbolForSlot(slots[i].integerValue);
        if(!name)continue;
        id candidate=items[i];
        if(candidate==NSNull.null || [uses countForObject:candidate]!=1)continue;
        UITabBarItem *item=candidate;
        UIImage *normal=fnGlassShowsIcon(mode)?fnGlassGlyph(name,NO,points):nil;
        UIImage *active=fnGlassShowsIcon(mode)?fnGlassGlyph(name,YES,points):nil;
        if(fnGlassShowsIcon(mode) && (!normal || !active))continue;
        NSMutableDictionary *record=[@{@"item":item,@"image":(id)item.image?:NSNull.null,
            @"selected":(id)item.selectedImage?:NSNull.null} mutableCopy];
        NSString *fallbackTitle=fnBottomLabels()[(NSUInteger)slots[i].intValue];
        if(!fnGlassShowsText(mode)){
            NSString *title=item.title;
            NSString *existingLabel=item.accessibilityLabel;
            NSString *label=existingLabel.length?existingLabel:title.length?title:fallbackTitle;
            record[@"label"]=(id)existingLabel?:NSNull.null;
            record[@"title"]=(id)title?:NSNull.null;
            item.title=@""; // An explicit empty title prevents UIKit from falling back to the controller title.
            record[@"appliedTitle"]=(id)item.title?:NSNull.null;
            item.accessibilityLabel=label;
            record[@"appliedLabel"]=label;
        }else if(!item.title.length){
            record[@"title"]=(id)item.title?:NSNull.null;
            item.title=fallbackTitle;
            record[@"appliedTitle"]=(id)item.title?:NSNull.null;
        }
        if(mode==FNGlassIconOnly){
            record[@"insets"]=[NSValue valueWithUIEdgeInsets:item.imageInsets];
            item.imageInsets=UIEdgeInsetsMake(5,0,-5,0);
            record[@"appliedInsets"]=[NSValue valueWithUIEdgeInsets:item.imageInsets];
        }else{
            if(mode==FNGlassTextOnly){
                record[@"offset"]=[NSValue valueWithUIOffset:item.titlePositionAdjustment];
                item.titlePositionAdjustment=UIOffsetMake(0,-10);
                record[@"appliedOffset"]=[NSValue valueWithUIOffset:item.titlePositionAdjustment];
            }
            NSMutableDictionary *fonts=[NSMutableDictionary dictionary];
            for(NSNumber *key in @[@(UIControlStateNormal),@(UIControlStateSelected)]){
                UIControlState control=key.unsignedIntegerValue;
                NSMutableDictionary *attrs=[[item titleTextAttributesForState:control] mutableCopy]?:[NSMutableDictionary dictionary];
                UIFont *font=[UIFont systemFontOfSize:text weight:control==UIControlStateSelected?UIFontWeightSemibold:UIFontWeightRegular];
                fonts[key]=@[attrs[NSFontAttributeName]?:NSNull.null,font];
                attrs[NSFontAttributeName]=font;
                [item setTitleTextAttributes:attrs forState:control];
            }
            record[@"fonts"]=fonts;
        }
        item.image=normal;
        item.selectedImage=active;
        record[@"appliedImage"]=(id)item.image?:NSNull.null;
        record[@"appliedSelected"]=(id)item.selectedImage?:NSNull.null;
        [records addObject:record];
    }
    state[@"glassItems"]=records;
    state[@"glassMode"]=signature;
}
