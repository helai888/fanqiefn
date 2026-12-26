// Navigation-icon module. Both UI modules have their own bundle-scoped plist.
#ifndef FG_PORTABLE
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#endif
#import "Metrics.h"
#import "LensRules.h"
#import "IconState.h"
#import "StabilityRules.h"
#ifdef FN_SOURCE_TARGET
#import "Original/FNIconHost.h"
#import "Original/FNHomeHost.h"
#endif
#import "NavigationRules.h"
#import "LaunchRules.h"

#import "IconPreferences.h"
#ifdef FN_SOURCE_TARGET
static NSString *const FGVersion = @"3.5.3.5-dev13";
#else
static NSString *const FGVersion = @"3.5.3.5";
#endif
static BOOL sawSettingsPage,sawPluginLink,sawAdjustRow;
static void endLaunch(FGLaunchEvent event);
static UIViewController *frontController(UIWindow *window);
static char kSurface,kQueued,kEntry,kGesture,kControllerEntry,kRowButton;
static const NSInteger FGRowTagBase=0x464700;
@class FQGISettingsEntry;
static NSHashTable<UIView *> *bars, *previews;
static NSHashTable<FQGISettingsEntry *> *entries;
static NSDictionary *saved;
static char kWindowTabs,kSelectedID;
static NSArray *windowTabs(UIWindow *window){
    return window?objc_getAssociatedObject(window,&kWindowTabs):nil;
}
static void rememberTabs(UIWindow *window,NSArray *tabs){
    if(window && tabs.count && ![windowTabs(window) isEqual:tabs])
        objc_setAssociatedObject(window,&kWindowTabs,tabs,OBJC_ASSOCIATION_COPY_NONATOMIC);
}
static NSUInteger revision;
static void scheduleBar(UIView *bar);
static void updateEntry(UIView *preview);
static void openEditor(UIView *source,NSString *origin);

// Dynamic calls are limited to the tab and settings UI. No plugin addresses, files or global UIKit swizzles.
@protocol FQGIBarAPI <NSObject>
- (NSArray *)items;
- (NSArray *)tabBarButtons;
- (NSInteger)selectIndex;
- (int)type;
- (NSString *)title;
- (UIView *)tabBarButton;
- (UIView *)tabLabel;
- (UIView *)tabImageIconView;
- (UIView *)customIconView;
- (UIView *)nativeBar;
- (UIView *)customTabBar;
@end
static BOOL kind(id obj,NSString *name){Class c=NSClassFromString(name);return c && [obj isKindOfClass:c];}
static BOOL nativeBar(UIView *bar){return kind(bar,@"FNNativeHomeTabBar");}
static NSArray *modes(void){return @[@"原样",@"文字",@"图文",@"图标"];}
static NSString *defaultSymbol(NSString *title){
    if([title containsString:@"书架"]||[title containsString:@"收藏"])return @"books.vertical";
    if([title containsString:@"福利"]||[title containsString:@"金币"]||[title containsString:@"赚钱"])return @"gift";
    if([title containsString:@"我的"]||[title containsString:@"个人"])return @"person";
    if([title containsString:@"听"])return @"headphones";
    if([title containsString:@"剧"]||[title containsString:@"视频"]||[title containsString:@"放映"])return @"play.rectangle";
    if([title containsString:@"发现"])return @"safari";
    if([title containsString:@"社区"]||[title containsString:@"圈"]||[title containsString:@"广场"])return @"bubble.left.and.bubble.right";
    if([title containsString:@"短篇"]||[title containsString:@"故事"])return @"doc.text";
    if([title containsString:@"首页"])return @"house";
    if([title containsString:@"搜索"])return @"magnifyingglass";
    if([title containsString:@"书"]||[title containsString:@"阅读"])return @"book";
    return @"square.grid.2x2";
}
static NSString *displayName(NSString *name,NSInteger i){return name.length?name:[NSString stringWithFormat:@"标签 %ld",(long)i+1];}
static NSArray *readTabs(UIView *bar){
    if(![bar respondsToSelector:@selector(items)])return nil;
    BOOL native=nativeBar(bar);NSArray *items=[(id<FQGIBarAPI>)bar items];
    if(![items isKindOfClass:NSArray.class]||items.count<2||items.count>10)return nil;
    NSMutableArray *tabs=[NSMutableArray array];NSCountedSet *counts=[NSCountedSet set];
    for(id<FQGIBarAPI> item in items){
        if(![item respondsToSelector:@selector(title)])return nil;
        NSString *name=[item title];if(![name isKindOfClass:NSString.class])name=@"";
        NSString *key;
        if(native&&[item isKindOfClass:UITabBarItem.class])key=fgTypeKey(((UITabBarItem *)item).tag);
        else if([item respondsToSelector:@selector(type)])key=fgTypeKey([item type]);
        else key=[@"title." stringByAppendingString:name];
        [counts addObject:key];
        [tabs addObject:@{@"id":key,@"title":name}];
    }
    NSMutableSet *seen=[NSMutableSet set];
    for(NSUInteger i=0;i<tabs.count;i++){
        NSString *key=tabs[i][@"id"], *name=tabs[i][@"title"];
        if([counts countForObject:key]>1){
            if(!name.length)return nil;
            key=[NSString stringWithFormat:@"%@:%@",key,name];
        }
        if([seen containsObject:key])return nil;
        [seen addObject:key];
        tabs[i]=@{@"id":key,@"title":displayName(name,i)};
    }
    return [tabs copy];
}
static UIImage *symbol(NSString *s,BOOL on){
    if(![s isKindOfClass:NSString.class]||!s.length||s.length>FGMaxSymbolLength)return nil;
    UIImageSymbolConfiguration *config=[UIImageSymbolConfiguration configurationWithPointSize:22 weight:on?UIImageSymbolWeightSemibold:UIImageSymbolWeightRegular];
    return [UIImage systemImageNamed:s withConfiguration:config];
}
static UIImage *art(NSDictionary *prefs,NSDictionary *tab,BOOL on){
    id normal=imageChoice(prefs,tab,NO), choice=on?imageChoice(prefs,tab,YES):normal;
    BOOL autoFill=on&&!choice;
    if(!choice)choice=normal;
    if([choice isKindOfClass:NSData.class]&&[choice length]<=FGMaxImageBytes){
        UIImage *u=[UIImage imageWithData:choice scale:3];if(u)return [u imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    }
    NSString *name=[choice isKindOfClass:NSString.class]?choice:defaultSymbol(tab[@"title"]);
    UIImage *img=autoFill?symbol([name stringByAppendingString:@".fill"],YES):nil;
    return img?:symbol(name,on)?:symbol(defaultSymbol(tab[@"title"]),on)?:symbol(@"circle",on);
}
static UIImage *colored(UIImage *image,UIColor *color){
    return image.renderingMode==UIImageRenderingModeAlwaysOriginal?image:[image imageWithTintColor:color renderingMode:UIImageRenderingModeAlwaysOriginal];
}
static CGRect fitImage(CGSize s,CGRect rect){
    if(s.width<=0||s.height<=0)return CGRectZero;
    CGFloat a=fgMin(rect.size.width/s.width,rect.size.height/s.height);
    return CGRectMake(CGRectGetMidX(rect)-a*s.width/2,CGRectGetMidY(rect)-a*s.height/2,a*s.width,a*s.height);
}
static UIImage *thumbnail(NSURL *url){
    if(!url.isFileURL)return nil;
    CGImageSourceRef src=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);if(!src)return nil;
    NSDictionary *opt=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
        (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES,
        (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@96};
    CGImageRef cg=CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)opt);CFRelease(src);
    if(!cg)return nil;
    UIImage *u=[UIImage imageWithCGImage:cg];CGImageRelease(cg);return u;
}

// A drawn glyph doesn't become another UILabel for the original plugin's recursive text styling.
@interface FQGIGlyph : UIView
@property(nonatomic,copy) NSDictionary *tab;
@property(nonatomic,strong) UIImage *icon;
@property(nonatomic,strong) UIColor *ink;
@property(nonatomic) BOOL selected;
@property(nonatomic) int mode, scaleIndex;
@property(nonatomic) CGFloat titleSize;
@property(nonatomic) NSUInteger version;
- (void)configure:(NSDictionary *)tab prefs:(NSDictionary *)prefs on:(BOOL)on color:(UIColor *)color font:(CGFloat)font live:(BOOL)live;
@end
@implementation FQGIGlyph
- (instancetype)initWithFrame:(CGRect)frame {
    if((self=[super initWithFrame:frame])){self.userInteractionEnabled=NO;self.opaque=NO;self.backgroundColor=UIColor.clearColor;self.contentMode=UIViewContentModeRedraw;self.accessibilityElementsHidden=YES;}
    return self;
}
- (void)configure:(NSDictionary *)tab prefs:(NSDictionary *)prefs on:(BOOL)on color:(UIColor *)color font:(CGFloat)font live:(BOOL)live {
    if(live&&_version==revision&&_selected==on&&[_tab isEqual:tab]&&[_ink isEqual:color]&&_titleSize==font)return;
    _tab=[tab copy];_ink=color;_selected=on;_version=revision;_mode=modeOf(prefs);_scaleIndex=sizeOf(prefs);_titleSize=font;
    _icon=(_mode==FGText||_mode==FGOriginal)?nil:art(prefs,tab,on);[self setNeedsDisplay];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old{[super traitCollectionDidChange:old];[self setNeedsDisplay];}
- (void)drawRect:(CGRect)dirty {
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    FGBox b=fgBox(w,h,_mode,_scaleIndex,_titleSize);
    if(b.icon>0&&_icon){
        CGRect sq=CGRectMake((w-b.icon)/2,b.top,b.icon,b.icon);
        [colored(_icon,_ink) drawInRect:fitImage(_icon.size,sq)];
    }
    if(b.font>0){
        NSString *text=_tab[@"title"];UIFont *f=[UIFont systemFontOfSize:b.font weight:_selected?UIFontWeightSemibold:UIFontWeightMedium];
        NSDictionary *attrs=@{NSFontAttributeName:f,NSForegroundColorAttributeName:_ink};
        CGSize s=[text sizeWithAttributes:attrs];CGFloat max=fgMax(1,w-4);
        if(s.width>max){f=[f fontWithSize:fgMax(8,b.font*max/s.width)];attrs=@{NSFontAttributeName:f,NSForegroundColorAttributeName:_ink};s=[text sizeWithAttributes:attrs];}
        [text drawAtPoint:CGPointMake((w-s.width)*0.5,b.top+b.icon+b.gap+(b.font*1.25-s.height)*0.5) withAttributes:attrs];
    }
}
@end

// Keep interaction, tab order, badges and the native glass selection indicator on the host.
// Only the original title/icon layers are muted, and only while a replacement is on screen.
// UIKit can draw a tab title without exposing a UILabel. In that case provide
// images through the item's public properties, not a guessed view hierarchy.
@interface FQGIImages : NSObject
@property(nonatomic,copy) NSDictionary *identity;
@property(nonatomic,strong) UIImage *normal,*selected,*applied,*appliedSelected;
@property(nonatomic) NSUInteger version;
@end
@implementation FQGIImages @end
static UIImage *itemArtwork(NSDictionary *tab,BOOL on){
    UIImage *image=art(saved,tab,on);if(!image)return nil;
    CGFloat width=(modeOf(saved)==FGIcon?25:21)+(sizeOf(saved)-1)*3;
    CGRect frame=CGRectMake(0,0,width,width);
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:frame.size];
    UIImage *icon=[renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        [image drawInRect:fitImage(image.size,frame)];
    }];
    return [icon imageWithRenderingMode:image.renderingMode==UIImageRenderingModeAlwaysOriginal?
            UIImageRenderingModeAlwaysOriginal:UIImageRenderingModeAlwaysTemplate];
}
static void restoreItem(UITabBarItem *item,FQGIImages *m){
    if(!m)return;
    if(m.applied&&item.image==m.applied)item.image=m.normal;
    if(m.appliedSelected&&item.selectedImage==m.appliedSelected)item.selectedImage=m.selected;
}
static void installItemImages(UITabBarItem *item,NSDictionary *tab,NSMapTable *backups){
    FQGIImages *m=[backups objectForKey:item];
    if(!m){m=[FQGIImages new];m.normal=item.image;m.selected=item.selectedImage;[backups setObject:m forKey:item];}
    if(!fgReuseArtwork(m.version,revision,[m.identity isEqual:tab])){
        m.identity=tab;
        m.applied=itemArtwork(tab,NO);m.appliedSelected=itemArtwork(tab,YES);m.version=revision;
    }
    if(m.applied&&![item.image isEqual:m.applied])item.image=m.applied;
    if(m.appliedSelected&&![item.selectedImage isEqual:m.appliedSelected])item.selectedImage=m.appliedSelected;
}

@interface FQGISurface : NSObject
@property(nonatomic,strong) NSMapTable<UITabBarItem *,FQGIImages *> *backups;
@property(nonatomic,strong) NSMapTable<UIView *,NSNumber *> *prior;
@property(nonatomic,strong) NSMutableArray<FQGIGlyph *> *glyphs;
- (void)restore;
@end
@implementation FQGISurface
- (instancetype)init {if((self=[super init])){_prior=[NSMapTable weakToStrongObjectsMapTable];_backups=[NSMapTable weakToStrongObjectsMapTable];_glyphs=[NSMutableArray array];}return self;}
- (void)restore {
    for(UITabBarItem *item in _backups.keyEnumerator.allObjects)restoreItem(item,[_backups objectForKey:item]);
    [_backups removeAllObjects];
    for(UIView *v in _prior.keyEnumerator.allObjects){if(v.layer.opacity==0)v.layer.opacity=[[_prior objectForKey:v] floatValue];}
    [_prior removeAllObjects];for(UIView *v in _glyphs)[v removeFromSuperview];[_glyphs removeAllObjects];
}
@end

static BOOL glassPlate(UIView *parent,BOOL allowSystem,int depth){
    if(!depth)return NO;
    for(UIView *v in parent.subviews){
        if(v.hidden||nativeBar(v)||[v isKindOfClass:FQGIGlyph.class])continue;
        if(kind(v,@"FNLegacyGlassView"))return YES;
        if(allowSystem&&[v isKindOfClass:UIVisualEffectView.class]&&kind(((UIVisualEffectView *)v).effect,@"UIGlassEffect"))return YES;
        if(depth>1&&![v isKindOfClass:UIControl.class]&&glassPlate(v,allowSystem,depth-1))return YES;
    }
    return NO;
}
static BOOL visibleBar(UIView *bar){
    if(!bar.window)return NO;
    for(UIView *v=bar;v;v=v.superview)if(v.hidden || v.alpha<=.01)return NO;
    return YES;
}
static BOOL hasGlass(UIView *bar){
    if(nativeBar(bar))return YES;
    if(!kind(bar,@"SSTabBar"))return NO;
    for(UIView *v in bar.subviews)if(nativeBar(v)&&visibleBar(v))return NO;
    for(UIGestureRecognizer *r in bar.gestureRecognizers)if(kind(r.delegate,@"FNLegacyLensGestureHandler"))return YES;
    return glassPlate(bar,[bar respondsToSelector:NSSelectorFromString(@"fn_refreshHomeGlass:")],4);
}
static void findParts(UIView *root,NSMutableArray *labels,NSMutableArray *images,int depth){
    if(depth<=0)return;
    for(UIView *v in root.subviews){
        if([v isKindOfClass:FQGIGlyph.class]||v.hidden)continue;
        if([v isKindOfClass:UILabel.class]){if(((UILabel *)v).text.length)[labels addObject:v];}
        else if([v isKindOfClass:UIImageView.class]&&((UIImageView *)v).image)[images addObject:v];
        else findParts(v,labels,images,depth-1);
    }
}
static UIView *buttonFor(UILabel *label,UIView *bar,CGFloat unit){
    UIView *candidate=nil;
    for(UIView *p=label.superview;p&&p!=bar;p=p.superview){
        CGSize s=p.bounds.size;
        if(s.width>unit*1.65)break;
        if(s.height>=30&&s.width>unit*.42){candidate=p;if([p isKindOfClass:UIControl.class])break;}
    }
    return candidate;
}
static void place(UIView *v,CGRect rect){if(!CGRectEqualToRect(v.frame,rect))v.frame=rect;}
static void clean(UIView *bar){
    FQGISurface *s=objc_getAssociatedObject(bar,&kSurface);
    if(s){[s restore];objc_setAssociatedObject(bar,&kSurface,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
}
// UIKit can temporarily clear selectedItem while rebuilding a bar. Never reuse
// a numeric index across different item orders or windows.
static NSInteger resolveSelection(UIView *bar,NSArray *tabs,UIWindow *window){
    NSInteger live=-1;
    if(nativeBar(bar)){
        UITabBar *tb=(UITabBar *)bar;
        if(tb.selectedItem)live=[tb.items indexOfObjectIdenticalTo:tb.selectedItem];
    }else if([bar respondsToSelector:@selector(selectIndex)]){
        live=[(id<FQGIBarAPI>)bar selectIndex];
    }
    NSMutableArray *keys=[NSMutableArray array];
    for(NSDictionary *tab in tabs)[keys addObject:tab[@"id"]];
    NSString *cached=window?objc_getAssociatedObject(window,&kSelectedID):nil;
    NSInteger index=fgResolveKeys(keys,live,cached);
    // A missing ID in a new list must not reappear after a later reorder.
    if(window && bar){
        NSString *key=index>=0?keys[index]:nil;
        if(![cached isEqual:key])objc_setAssociatedObject(window,&kSelectedID,key,OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return index;
}
static void drawBar(UIView *bar){
    if(bar.hidden){clean(bar);return;}
    NSArray *tabs=readTabs(bar);if(!tabs.count){clean(bar);return;}
    rememberTabs(bar.window,tabs);
    NSInteger sel=resolveSelection(bar,tabs,bar.window);
    if(modeOf(saved)==FGOriginal){clean(bar);return;}
    BOOL native=nativeBar(bar);CGSize box=bar.bounds.size;
    NSArray *models=[(id<FQGIBarAPI>)bar items];if(models.count!=tabs.count){clean(bar);return;}
    if(box.width<120||box.height<24||box.height>box.width*.62){clean(bar);return;}
    CGFloat unit=box.width/tabs.count;
    NSArray *buttons=nil;NSMutableArray *allLabels=[NSMutableArray array], *allImages=[NSMutableArray array];
    NSCountedSet *titles=nil;
    if(native){
        titles=[NSCountedSet set];
        for(NSDictionary *tab in tabs)[titles addObject:tab[@"title"]];
        findParts(bar,allLabels,allImages,14);
    }else{
        if(![bar respondsToSelector:@selector(tabBarButtons)]||![bar respondsToSelector:@selector(selectIndex)]){clean(bar);return;}
        buttons=[(id<FQGIBarAPI>)bar tabBarButtons];
        if(![buttons isKindOfClass:NSArray.class])buttons=nil;
    }
    FQGISurface *s=objc_getAssociatedObject(bar,&kSurface);
    if(!s){s=[FQGISurface new];objc_setAssociatedObject(bar,&kSurface,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
    NSMutableSet *mute=[NSMutableSet set];NSUInteger used=0;
    for(NSUInteger i=0;i<tabs.count;i++){
        NSDictionary *tab=tabs[i];NSString *title=tab[@"title"];
        UIView *button=nil;UILabel *label=nil;NSMutableSet *parts=[NSMutableSet set];
        CGRect r=CGRectZero;
        if(native){
            UITabBarItem *item=models[i];if(![item isKindOfClass:UITabBarItem.class])continue;
            // UIKit owns ambiguous titles. Use each item's own image slot rather
            // than hiding two controls and painting twice at the first label.
            if([titles countForObject:title]==1)for(UILabel *lab in allLabels){
                if(![lab.text isEqualToString:title])continue;
                CGRect anchor=[lab convertRect:lab.bounds toView:bar];
                if(!CGRectIntersectsRect(anchor,bar.bounds))continue;
                UIView *candidate=buttonFor(lab,bar,unit);
                CGRect cell=candidate?[candidate convertRect:candidate.bounds toView:bar]:CGRectZero;
                if(!candidate||cell.size.height<22||cell.size.width<18||cell.size.width>unit*1.66||!CGRectIntersectsRect(cell,bar.bounds)){
                    FGSlot fallback=fgLabelSlot(box.width,box.height,unit,CGRectGetMidX(anchor),CGRectGetMidY(anchor));
                    if(!fallback.w)continue;
                    cell=CGRectMake(fallback.x,fallback.y,fallback.w,fallback.h);
                    candidate=nil;
                }
                if(!label){label=lab;r=cell;}
                [parts addObject:lab];
                for(UIImageView *icon in allImages){
                    CGSize sz=icon.bounds.size;
                    if(sz.width<=8||sz.width>44||sz.height<=8||sz.height>44)continue;
                    if(candidate?[icon isDescendantOfView:candidate]:CGRectIntersectsRect([icon convertRect:icon.bounds toView:bar],cell))
                        [parts addObject:icon];
                }
            }
            FQGIImages *old=[s.backups objectForKey:item];
            if(!label&&modeOf(saved)>=FGBoth){installItemImages(item,tab,s.backups);continue;}
            // A newly assigned image may itself create a UILabel in the next layout.
            // Leave the backing image in place under the glyph until text/original
            // mode is requested; otherwise UIKit could bounce between two layouts.
            if(old&&modeOf(saved)==FGText){restoreItem(item,old);[s.backups removeObjectForKey:item];}
            if(!label)continue;
        }else{
            id<FQGIBarAPI> item=models[i];
            if([item respondsToSelector:@selector(tabBarButton)])button=[item tabBarButton];
            if(![button isKindOfClass:UIView.class]||![button isDescendantOfView:bar])
                button=buttons.count==tabs.count?buttons[i]:nil;
            if(![button isKindOfClass:UIView.class]||button.hidden||![button isDescendantOfView:bar])continue;
            r=[button convertRect:button.bounds toView:bar];
            id<FQGIBarAPI> obj=(id)button;
            if([obj respondsToSelector:@selector(tabLabel)]){
                UIView *l=[obj tabLabel];if([l isKindOfClass:UILabel.class]&&[l isDescendantOfView:button])label=(UILabel *)l;
            }
            if(label)[parts addObject:label];
            if([obj respondsToSelector:@selector(tabImageIconView)]){
                UIView *v=[obj tabImageIconView];if([v isKindOfClass:UIView.class]&&v!=button&&[v isDescendantOfView:button])[parts addObject:v];
            }
            if([item respondsToSelector:@selector(customIconView)]){
                UIView *v=[item customIconView];if([v isKindOfClass:UIView.class]&&v!=button&&[v isDescendantOfView:button])[parts addObject:v];
            }
            if(!label){NSMutableArray *labs=[NSMutableArray array];findParts(button,labs,[NSMutableArray array],5);
                for(UILabel *l in labs)if([l.text isEqualToString:title]){label=l;[parts addObject:l];}}
        }
        if(!parts.count)continue;
        if(r.size.height<22||r.size.width<18||r.size.width>unit*1.66)continue;
        CGFloat h=fgMin(r.size.height,56),w=fgMin(r.size.width,unit);
        if(!CGRectIntersectsRect(r,bar.bounds))continue;
        [mute unionSet:parts];BOOL on=fgIconOn(i,sel);
        if(used>=s.glyphs.count){
            FQGIGlyph *g=[[FQGIGlyph alloc] initWithFrame:CGRectZero];g.clipsToBounds=YES;
            [s.glyphs addObject:g];[bar addSubview:g];
        }
        FQGIGlyph *g=s.glyphs[used++];
        if(g.superview!=bar)[bar addSubview:g];
        if(g.hidden)g.hidden=NO;
        if(g.layer.zPosition!=2)g.layer.zPosition=2;
        if(g.layer.opacity!=1)g.layer.opacity=1;
        place(g,CGRectMake(CGRectGetMidX(r)-w*.5,CGRectGetMidY(r)-h*.5,w,h));
        UIColor *color=on?(bar.tintColor?:UIColor.systemBlueColor):UIColor.labelColor;
        if(!native&&label.textColor)color=label.textColor;
        if([color isEqual:UIColor.clearColor])color=on?UIColor.systemBlueColor:UIColor.labelColor;
        [g configure:tab prefs:saved on:on color:color font:label.font.pointSize live:YES];
    }
    while(s.glyphs.count>used){[s.glyphs.lastObject removeFromSuperview];[s.glyphs removeLastObject];}
    for(UIView *v in s.prior.keyEnumerator.allObjects)if(![mute containsObject:v]){
        if(v.layer.opacity==0)v.layer.opacity=[[s.prior objectForKey:v] floatValue];[s.prior removeObjectForKey:v];
    }
    for(UIView *v in mute){
        if(![s.prior objectForKey:v]||v.layer.opacity>0)[s.prior setObject:@(v.layer.opacity) forKey:v];
        if(v.layer.opacity!=0)v.layer.opacity=0;
    }
}

@interface FQGIShortcut : NSObject
+ (void)tap:(UITapGestureRecognizer *)r;
+ (void)entry:(UIButton *)b;
+ (void)rowEntry:(UIButton *)b;
+ (void)preview:(UIButton *)b;
@end
@implementation FQGIShortcut
+ (void)tap:(UITapGestureRecognizer *)r {if(hasGlass(r.view))openEditor(r.view,@"底栏手势");}
+ (void)entry:(UIButton *)b {openEditor(b,@"液态玻璃分组");}
+ (void)rowEntry:(UIButton *)b {openEditor(b,b.tag==FGRowTagBase+FGRowPluginLink?@"设置列表":@"参数行");}
+ (void)preview:(UIButton *)b {openEditor(b,@"参数预览");}
@end
#ifdef FN_SOURCE_TARGET
typedef enum { FGHostOff, FGHostClassic, FGHostNative } FGHostMode;
static NSString *const nativeKey=@"local.fq.glassicons.dev.nativeHost";
static NSString *const classicKey=@"local.fq.glassicons.dev.classicHost";
static FGHostMode savedHostMode(void){
    NSUserDefaults *store=NSUserDefaults.standardUserDefaults;
    if([store boolForKey:nativeKey])return FGHostNative;
    return [store boolForKey:classicKey]?FGHostClassic:FGHostOff;
}
#endif
static void updateBar(UIView *bar){
    if(!bar)return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
#ifdef FN_SOURCE_TARGET
        if(kind(bar,@"SSTabBar")){
            FGHostMode mode=visibleBar(bar) && modeOf(saved)!=FGOriginal?savedHostMode():FGHostOff;
            FNUpdateHomeHost(bar,mode==FGHostNative,mode==FGHostClassic);
        }
#endif
        BOOL active=visibleBar(bar)&&hasGlass(bar);
        UITapGestureRecognizer *r=objc_getAssociatedObject(bar,&kGesture);
        if(active&&!r){
            r=[[UITapGestureRecognizer alloc] initWithTarget:FQGIShortcut.class action:@selector(tap:)];
            r.numberOfTouchesRequired=2;r.cancelsTouchesInView=NO;r.delaysTouchesEnded=NO;
            [bar addGestureRecognizer:r];objc_setAssociatedObject(bar,&kGesture,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if(!active && visibleBar(bar) && !windowTabs(bar.window).count)rememberTabs(bar.window,readTabs(bar));
        if(!active&&r){[bar removeGestureRecognizer:r];objc_setAssociatedObject(bar,&kGesture,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
        if(active)drawBar(bar);else clean(bar);
    } @catch(NSException *ex) {
#ifdef FN_SOURCE_TARGET
        if(kind(bar,@"SSTabBar"))FNUpdateHomeHost(bar,NO,NO);
        else if(nativeBar(bar) && kind(bar.superview,@"SSTabBar"))FNUpdateHomeHost(bar.superview,NO,NO);
#endif
        clean(bar);
    } @finally {[CATransaction commit];}
}
static void scheduleBar(UIView *bar){
    if(!bar)return;
    int state=[objc_getAssociatedObject(bar,&kQueued) intValue];
    int next=fgRequest(state);
    if(next!=state)objc_setAssociatedObject(bar,&kQueued,@(next),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if(state!=FGIdle)return;
    __weak UIView *weak=bar;
    dispatch_async(dispatch_get_main_queue(),^{
        UIView *b=weak;if(!b)return;
        @try {
            [bars addObject:b];
            objc_setAssociatedObject(b,&kQueued,@(FGDrawing),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            updateBar(b);
            if([objc_getAssociatedObject(b,&kQueued) intValue]==FGDirty){
                objc_setAssociatedObject(b,&kQueued,@(FGTrailing),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                updateBar(b);
            }
        } @finally {objc_setAssociatedObject(b,&kQueued,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
    });
}

// Direct path for the source-only target. Coalesce with layout and save notifications.
void FNRenderIcons(UIView *bar){
    if(!bar)return;
    scheduleBar(bar);
    if(!nativeBar(bar)){
        for(UIView *child in bar.subviews)if(nativeBar(child))scheduleBar(child);
    }
}

#pragma mark - Main settings page
@protocol FQGISettingsAPI <NSObject>
- (NSArray *)cellItemsArrs;
- (NSArray *)rows;
- (NSString *)titleStr;
- (UILabel *)leftLabel;
- (UITableView *)tableView;
@end

typedef CGFloat (*FGFooterHeight)(id,SEL,UITableView *,NSInteger);
typedef UIView *(*FGFooterView)(id,SEL,UITableView *,NSInteger);
static FGFooterHeight baseHeight;
static FGFooterView baseFooter;
static void schedulePageShortcut(UIViewController *vc);

// Per-controller state, not a shared button on a window or on UINavigationBar.
// Page identity and the optional section footer are deliberately independent.
@interface FQGIPageState : NSObject
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,weak) UITableView *headerTable, *matchedTable;
@property(nonatomic,weak) UIView *footerView;
@property(nonatomic) NSInteger glassSection;
@property(nonatomic,strong) UIBarButtonItem *item;
@property(nonatomic,strong) UIButton *button;
@property(nonatomic) FGShortcutSite site;
@property(nonatomic) BOOL queued, footerCalled, sectionMatched, footerCreated, reported;
- (void)showIcons;
@end
@implementation FQGIPageState
- (void)showIcons {
    UIViewController *vc=self.owner;
    if(!vc.viewIfLoaded.window || vc.presentedViewController)return;
    NSString *origin=self.site==FGNavigationItem?@"导航栏":self.site==FGTitleButton?@"标题栏":@"列表顶部";
    openEditor(vc.viewIfLoaded,origin);
}
@end

static FQGIPageState *pageState(UIViewController *vc){
    FQGIPageState *state=objc_getAssociatedObject(vc,&kControllerEntry);
    if(!state){
        state=[FQGIPageState new];state.owner=vc;state.glassSection=-1;
        objc_setAssociatedObject(vc,&kControllerEntry,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

// Do not mistake a link in an ordinary settings cell for the page heading.
// Only inspect a bounded part of this controller's own view, never other windows.
static BOOL titleEquals(NSString *title,NSString *expected){
    return [[title stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] isEqualToString:expected];
}
static UILabel *findLabel(UIView *root,NSString *text,int depth){
    if(!root || depth<=0 || root.hidden || root.alpha<0.01 ||
       [root isKindOfClass:UITableView.class] || [root isKindOfClass:UICollectionView.class])return nil;
    if([root isKindOfClass:UILabel.class]){
        UILabel *label=(UILabel *)root;
        return titleEquals(label.text,text)?label:nil;
    }
    for(UIView *child in root.subviews){
        UILabel *label=findLabel(child,text,depth-1);
        if(label)return label;
    }
    return nil;
}

// The link on the app settings page is a *cell*, not a navigation title.
// Recognize it independently of the plugin controller or section numbering.
static FGRowRole roleForTitle(NSString *text){
    if(![text isKindOfClass:NSString.class])return FGRowOther;
    NSString *s=[text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return fgTitleRole(s.UTF8String);
}
static UILabel *rowLabel(UIView *root,int depth){
    if(depth<=0 || root.hidden || root.alpha<.01 || [root isKindOfClass:UIButton.class])return nil;
    if([root isKindOfClass:UILabel.class]){
        UILabel *label=(UILabel *)root;
        return roleForTitle(label.text)!=FGRowOther?label:nil;
    }
    for(UIView *child in root.subviews){
        UILabel *found=rowLabel(child,depth-1);if(found)return found;
    }
    return nil;
}
static void removeRowButton(UITableViewCell *cell){
    UIButton *old=objc_getAssociatedObject(cell,&kRowButton);
    if(!old)return;
    [old removeFromSuperview];
    objc_setAssociatedObject(cell,&kRowButton,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
// The same action works even when the original plugin only supplies its own
// custom bar or never requests a section footer. Do not change its tap target,
// accessory view, row height, switch or reuse identifier.
static FGRowRole syncRowButton(UITableViewCell *cell,FQGIPageState *state){
    if(!cell)return FGRowOther;
    id<FQGISettingsAPI> api=(id)cell;
    UILabel *label=[api respondsToSelector:@selector(leftLabel)]?[api leftLabel]:nil;
    if(![label isKindOfClass:UILabel.class] || label.hidden || ![label isDescendantOfView:cell] ||
       roleForTitle(label.text)==FGRowOther)label=rowLabel(cell,9);
    FGRowRole role=roleForTitle(label.text);
    if(!label && [api respondsToSelector:@selector(titleStr)])role=roleForTitle([api titleStr]);
    if(role==FGRowPluginLink)sawPluginLink=YES;
    if(role==FGRowAdjust)sawAdjustRow=YES;
    if(role!=FGRowPluginLink && role!=FGRowAdjust){
        removeRowButton(cell);return role;
    }
    if(!state){
        UIView *parent=cell.superview;
        while(parent && ![parent isKindOfClass:UITableView.class])parent=parent.superview;
        if(parent)state=objc_getAssociatedObject(((UITableView *)parent).dataSource,&kControllerEntry);
    }
    UIView *footer=state.footerView;
    BOOL shown=footer.window && footer.window==cell.window && !footer.hidden && footer.alpha>.01 &&
        CGRectGetHeight(footer.bounds)>=44 && CGRectIntersectsRect([footer convertRect:footer.bounds toView:cell.window],cell.window.bounds);
    if(!fgNeedsRowButton(role,shown)){
        removeRowButton(cell);return role;
    }
    CGRect bounds=cell.bounds;
    CGFloat labelEnd=role==FGRowPluginLink?108:172;
    CGFloat centerY=CGRectGetMidY(bounds);
    if(label && !CGRectIsEmpty(label.bounds)){
        CGRect r=[label convertRect:label.bounds toView:cell];
        labelEnd=CGRectGetMinX(r)-CGRectGetMinX(bounds)+MIN(CGRectGetWidth(r),MAX(0,label.intrinsicContentSize.width));
        centerY=CGRectGetMidY(r);
    }
    CGFloat width=fgRowButtonWidth(CGRectGetWidth(bounds),labelEnd);
    if(!width || CGRectGetHeight(bounds)<36){removeRowButton(cell);return role;}
    UIButton *button=objc_getAssociatedObject(cell,&kRowButton);
    if(!button){
        button=[UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:@"图标" forState:UIControlStateNormal];
        button.titleLabel.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        button.tintColor=[UIColor colorWithRed:.94 green:.32 blue:.075 alpha:1];
        button.accessibilityLabel=@"导航图标设置";
        button.accessibilityIdentifier=@"FQGlassIcons.row";
        [button addTarget:FQGIShortcut.class action:@selector(rowEntry:) forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(cell,&kRowButton,button,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // Do not use a small tag: the host may use viewWithTag: to locate its own views.
    button.tag=FGRowTagBase+role;
    CGFloat h=MIN(44,CGRectGetHeight(bounds));
    CGFloat y=MAX(CGRectGetMinY(bounds),MIN(centerY-h/2,CGRectGetMaxY(bounds)-h));
    place(button,CGRectMake(CGRectGetMaxX(bounds)-56-width,y,width,h));
    if(button.superview!=cell)[cell addSubview:button];
    else if(cell.subviews.lastObject!=button)[cell bringSubviewToFront:button];
    return role;
}

static BOOL isPluginPage(FQGIPageState *state,UILabel *customTitle,UITableView *table){
    UIViewController *vc=state.owner;
    BOOL title=customTitle!=nil || titleEquals(vc.title,@"番茄净化") ||
        titleEquals(vc.navigationItem.title,@"番茄净化") || findLabel(vc.navigationItem.titleView,@"番茄净化",5)!=nil;
    if(!table)return title;
    if(state.matchedTable && state.matchedTable!=table){
        state.matchedTable=nil;state.footerView=nil;state.sectionMatched=NO;
    }
    if(!state.matchedTable)state.glassSection=-1;
    NSInteger toggle=-1,adjust=-1;
    // Always inspect visible rows, including on pages where the title matched.
    // Only use a pair from this table, in one section, in this layout pass.
    for(UITableViewCell *cell in table.visibleCells){
        FGRowRole role=syncRowButton(cell,state);
        if(role==FGRowPluginLink && state.matchedTable==table){
            // A reused table now shows the host settings, not the plugin page.
            state.matchedTable=nil;state.glassSection=-1;state.sectionMatched=NO;
        }
        if(role!=FGRowSwitch && role!=FGRowAdjust)continue;
        NSIndexPath *index=[table indexPathForCell:cell];if(!index)continue;
        if(role==FGRowSwitch)toggle=index.section;
        else adjust=index.section;
    }
    if(fgConfirmSection(toggle,adjust,state.glassSection)){
        state.matchedTable=table;state.glassSection=adjust;
        // Height can be queried before the cells even exist. Requery only
        // the confirmed group once, after cell construction, never in a delegate.
        if(!state.sectionMatched && state.footerCalled && baseHeight && baseFooter &&
           table.dataSource==(id)vc && table.delegate==(id)vc && !table.hasUncommittedUpdates &&
           adjust<table.numberOfSections){
            [UIView performWithoutAnimation:^{
                [table reloadSections:[NSIndexSet indexSetWithIndex:adjust] withRowAnimation:UITableViewRowAnimationNone];
            }];
        }
    }
    return fgPluginPage(title,toggle,adjust) || state.matchedTable==table;
}

// Use the actual title's location on custom bars. Avoid a scrolling root,
// clipped positions, and the host's existing interactive controls.
static CGRect titleButtonFrame(UIView *root,UILabel *title,UIButton *own){
    if(!title || [root isKindOfClass:UIScrollView.class])return CGRectZero;
    CGRect label=[title convertRect:title.bounds toView:root];
    CGFloat right=CGRectGetMaxX(root.bounds)-root.safeAreaInsets.right-12;
    CGFloat centerY=CGRectGetMidY(label);
    CGRect frame=CGRectMake(right-60,centerY-22,60,44);
    if(!CGRectContainsRect(root.bounds,frame) || centerY>CGRectGetMinY(root.bounds)+root.safeAreaInsets.top+100 ||
       CGRectGetMidX(label)+title.intrinsicContentSize.width/2+6>CGRectGetMinX(frame))return CGRectZero;
    for(int i=0;i<3;i++){
        CGPoint point=CGPointMake(CGRectGetMinX(frame)+8+i*22,centerY);
        for(UIView *v=[root hitTest:point withEvent:nil];v && v!=root && v!=own;v=v.superview){
            if([v isKindOfClass:UIControl.class] || [v isKindOfClass:UIScrollView.class] || v.gestureRecognizers.count)return CGRectZero;
        }
    }
    return frame;
}

static void syncPageShortcut(UIViewController *vc,FQGIPageState *state){
    UIView *root=vc.viewIfLoaded;
    if(!root.window || vc.isBeingDismissed || vc.isMovingFromParentViewController)return;
    UINavigationController *nav=vc.navigationController;
    if(nav && nav.topViewController!=vc && vc.parentViewController==nav)return;
    UINavigationItem *item=vc.navigationItem;
    UITableView *table=[vc respondsToSelector:@selector(tableView)]?[(id<FQGISettingsAPI>)vc tableView]:nil;
    if(![table isKindOfClass:UITableView.class] || ![table isDescendantOfView:root])table=nil;
    UILabel *title=findLabel(root,@"番茄净化",7);
    BOOL plugin=isPluginPage(state,title,table);
    UINavigationBar *bar=nav.navigationBar;
    BOOL systemBar=bar.window==root.window && !nav.isNavigationBarHidden && !bar.hidden &&
        bar.alpha>0.01 && bar.topItem==item && !CGRectIsEmpty(bar.bounds);
    CGRect frame=plugin && !systemBar?titleButtonFrame(root,title,state.button):CGRectZero;
    BOOL freeHeader=table && (!table.tableHeaderView || table.tableHeaderView==state.button);
    FGShortcutSite site=fgShortcutSite(plugin,systemBar,!CGRectIsEmpty(frame),freeHeader);

    // A reused controller or a change of bar style must not leave a duplicate
    // control. Remove only the exact item/header that this module installed.
    if(site!=FGNavigationItem && state.item && [item.rightBarButtonItems containsObject:state.item]){
        NSMutableArray *remaining=[item.rightBarButtonItems mutableCopy];
        [remaining removeObjectIdenticalTo:state.item];item.rightBarButtonItems=remaining.count?remaining:nil;
    }
    UITableView *old=state.headerTable;
    if(old && (site!=FGTableHeader || old!=table)){
        if(old.tableHeaderView==state.button)old.tableHeaderView=nil;
        state.headerTable=nil;
    }
    if(state.site==FGTitleButton && site!=FGTitleButton)[state.button removeFromSuperview];
    if(!state.reported || state.site!=site){
        NSLog(@"[FQGI] %@ 设置页：已识别=%d 入口=%d 页脚回调=%d 匹配=%d",FGVersion,
              plugin,(int)site,state.footerCalled,state.sectionMatched);
        state.reported=YES;
    }
    state.site=site;
    if(site==FGNoShortcut)return;
    if(site==FGNavigationItem){
        if(!state.item){
            state.item=[[UIBarButtonItem alloc] initWithTitle:@"图标" style:UIBarButtonItemStylePlain target:state action:@selector(showIcons)];
            state.item.accessibilityLabel=@"导航图标设置";
            state.item.accessibilityIdentifier=@"FQGlassIcons.nav";
        }
        NSArray *current=item.rightBarButtonItems?:@[];
        if(![current containsObject:state.item])item.rightBarButtonItems=[current arrayByAddingObject:state.item];
        return;
    }
    if(!state.button){
        state.button=[UIButton buttonWithType:UIButtonTypeSystem];
        state.button.accessibilityLabel=@"导航图标设置";
        state.button.accessibilityIdentifier=@"FQGlassIcons.shortcut";
        [state.button addTarget:state action:@selector(showIcons) forControlEvents:UIControlEventTouchUpInside];
    }
    UIButton *button=state.button;
    NSString *text=site==FGTitleButton?@"图标":@"导航图标设置";
    if(![button.currentTitle isEqualToString:text])[button setTitle:text forState:UIControlStateNormal];
    if(site==FGTitleButton){
        place(button,frame);
        if(button.superview!=root)[root addSubview:button];
    }else if(table.tableHeaderView!=button){
        place(button,CGRectMake(0,0,table.bounds.size.width,48));
        state.headerTable=table;table.tableHeaderView=button;
    }
}

// Wait for the host to finish laying out its navigation item. Coalesce layout
// callbacks, and don't retain controllers past dismissal.
static void schedulePageShortcut(UIViewController *vc){
    FQGIPageState *state=pageState(vc);
    if(state.queued)return;
    state.queued=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        state.queued=NO;
        UIViewController *owner=state.owner;
        if(owner)syncPageShortcut(owner,state);
    });
}

// Keep the original glass footer as an optional entry without changing rows.
@interface FQGISettingsEntry : UIView
@property(nonatomic,strong) UIButton *button;
@property(nonatomic,strong) UILabel *nameLabel, *modeLabel;
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,strong) UIImageView *grid, *chevron;
- (void)refreshMode;
@end
@implementation FQGISettingsEntry
- (instancetype)initWithFrame:(CGRect)frame {
    if((self=[super initWithFrame:frame])){
        _button=[UIButton buttonWithType:UIButtonTypeSystem];
        _button.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
        _button.layer.cornerRadius=8;
        _button.accessibilityLabel=@"导航图标设置";
        _button.accessibilityIdentifier=@"FQGlassIcons.settings";
        [_button addTarget:FQGIShortcut.class action:@selector(entry:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_button];
        _grid=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"square.grid.2x2.fill"]];
        _grid.contentMode=UIViewContentModeScaleAspectFit;
        _grid.tintColor=[UIColor colorWithRed:1 green:0.40 blue:0.13 alpha:1];
        _nameLabel=[UILabel new];_nameLabel.text=@"导航图标设置";
        _nameLabel.textColor=UIColor.labelColor;_nameLabel.font=[UIFont systemFontOfSize:16];
        _nameLabel.adjustsFontSizeToFitWidth=YES;_nameLabel.minimumScaleFactor=.8;
        _modeLabel=[UILabel new];_modeLabel.textAlignment=NSTextAlignmentRight;
        _modeLabel.font=[UIFont systemFontOfSize:15];_modeLabel.textColor=UIColor.secondaryLabelColor;
        _chevron=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
        _chevron.contentMode=UIViewContentModeScaleAspectFit;_chevron.tintColor=UIColor.tertiaryLabelColor;
        for(UIView *part in @[_grid,_nameLabel,_modeLabel,_chevron]){
            part.userInteractionEnabled=NO;part.isAccessibilityElement=NO;[_button addSubview:part];
        }
        [self refreshMode];[entries addObject:self];
    }return self;
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if(self.owner)schedulePageShortcut(self.owner);
}
- (void)refreshMode {
    _modeLabel.text=modes()[modeOf(saved)];_button.accessibilityValue=_modeLabel.text;
}
- (void)layoutSubviews {
    [super layoutSubviews];CGFloat width=self.bounds.size.width;
    CGFloat pad=width>340?16:12,w=fgMax(0,width-2*pad);
    place(_button,CGRectMake(pad,8,w,50));
    place(_grid,CGRectMake(19,15,20,20));
    place(_nameLabel,CGRectMake(49,0,fgMax(0,w-138),50));
    place(_modeLabel,CGRectMake(w-86,0,48,50));
    place(_chevron,CGRectMake(w-30,17,10,16));
}
@end

static NSString *footerStatus(UIViewController *owner){
    FQGIPageState *state=objc_getAssociatedObject(owner,&kControllerEntry);
    if(!state)return nil;
    if(!baseHeight || !baseFooter)return @"页脚未连接";
    if(state.footerCreated)return @"页脚已生成";
    if(state.sectionMatched)return @"分组已匹配";
    return state.footerCalled?@"分组未匹配":@"页脚未回调";
}
static FGRowRole modelRole(id value){
    if(kind(value,@"SSSettingRow") && [value respondsToSelector:@selector(titleStr)])
        value=[(id<FQGISettingsAPI>)value titleStr];
    if([value isKindOfClass:NSString.class]){
        FGRowRole named=roleForTitle(value);if(named!=FGRowOther)return named;
        if(![value isEqualToString:[@([value integerValue]) stringValue]])return FGRowOther;
    }else if(![value isKindOfClass:NSNumber.class])return FGRowOther;
    return fgModelRow([value integerValue]);
}
static BOOL isGlassSection(id<FQGISettingsAPI> owner,UITableView *table,NSInteger section){
    if(!baseHeight || !baseFooter || !table || section<0)return NO;
    FQGIPageState *state=objc_getAssociatedObject(owner,&kControllerEntry);
    if(state.matchedTable==table && state.glassSection==section)return YES;
    if(![owner respondsToSelector:@selector(cellItemsArrs)])return NO;
    NSArray *sections=[owner cellItemsArrs];
    if(![sections isKindOfClass:NSArray.class] || (NSUInteger)section>=sections.count)return NO;
    id group=sections[section];
    if(kind(group,@"SSSettingSection") && [group respondsToSelector:@selector(rows)])
        group=[(id<FQGISettingsAPI>)group rows];
    if(![group isKindOfClass:NSArray.class])return NO;
    BOOL heading=NO,toggle=NO,adjust=NO;
    for(id value in (NSArray *)group){
        FGRowRole role=modelRole(value);
        heading|=role==FGRowHeading;toggle|=role==FGRowSwitch;adjust|=role==FGRowAdjust;
    }
    return fgGlassSection(heading,toggle,adjust);
}
static CGFloat glassHeight(id owner,SEL sel,UITableView *tv,NSInteger section){
    FQGIPageState *state=pageState(owner);state.footerCalled=YES;
    if(isGlassSection(owner,tv,section)){state.sectionMatched=YES;return 58;}
    return baseHeight(owner,sel,tv,section);
}
static UIView *glassFooter(id owner,SEL sel,UITableView *tv,NSInteger section){
    FQGIPageState *state=pageState(owner);state.footerCalled=YES;
    if(isGlassSection(owner,tv,section)){
        state.sectionMatched=YES;state.footerCreated=YES;
        FQGISettingsEntry *view=[[FQGISettingsEntry alloc] initWithFrame:CGRectMake(0,0,tv.bounds.size.width,58)];
        view.owner=owner;state.footerView=view;
        return view;
    }
    return baseFooter(owner,sel,tv,section);
}

#pragma mark - Editor
static void note(UIViewController *owner,NSString *title,NSString *text){
    if(!owner||owner.presentedViewController)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:text preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [owner presentViewController:a animated:YES completion:nil];
}
static UITableViewCell *row(NSString *title,NSString *detail,NSString *sym){
    UITableViewCell *c=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    c.textLabel.text=title;c.detailTextLabel.text=detail;c.detailTextLabel.font=[UIFont systemFontOfSize:13];
    if(sym)c.imageView.image=symbol(sym,NO);return c;
}
static void pin(UIView *child,UIView *host,CGFloat x,CGFloat y){
    child.translatesAutoresizingMaskIntoConstraints=NO;
    [host addSubview:child];
    [NSLayoutConstraint activateConstraints:@[
        [child.leadingAnchor constraintEqualToAnchor:host.leadingAnchor constant:x],
        [child.trailingAnchor constraintEqualToAnchor:host.trailingAnchor constant:-x],
        [child.topAnchor constraintEqualToAnchor:host.topAnchor constant:y],
        [child.bottomAnchor constraintEqualToAnchor:host.bottomAnchor constant:-y]]];
}
static UITableViewCell *segments(NSArray *names,NSInteger index,id target,SEL callback,NSString *name){
    UITableViewCell *c=row(nil,nil,nil);c.selectionStyle=UITableViewCellSelectionStyleNone;
    UISegmentedControl *ctl=[[UISegmentedControl alloc] initWithItems:names];ctl.selectedSegmentIndex=index;ctl.accessibilityLabel=name;
    [ctl addTarget:target action:callback forControlEvents:UIControlEventValueChanged];pin(ctl,c.contentView,12,11);return c;
}
static NSString *choiceLabel(id value){
    if([value isKindOfClass:NSData.class])return @"自选图片";
    if([value isKindOfClass:NSString.class])return @"系统符号";return @"自动";
}
static NSArray *catalog(void){
    static NSArray *list;
    if(!list){
        NSArray *names=@[@"house",@"book",@"books.vertical",@"bookmark",@"doc.text",@"gift",@"star",@"heart",@"crown",@"flame",
            @"play.rectangle",@"play.circle",@"film",@"tv",@"headphones",@"person",@"person.crop.circle",@"person.2",@"bubble.left",@"bell",
            @"safari",@"magnifyingglass",@"square.grid.2x2",@"location",@"map",@"moon",@"sun.max",@"leaf",@"cloud",@"sparkles",
            @"bolt",@"hare",@"pawprint",@"paperplane",@"music.note",@"tray",@"folder",@"bag",@"cart",@"gearshape"];
        NSMutableArray *good=[NSMutableArray array];for(NSString *s in names)if(symbol(s,NO))[good addObject:s];list=[good copy];
    }return list;
}
@interface FQGIChooser : UITableViewController <PHPickerViewControllerDelegate,UIDocumentPickerDelegate>
@property(nonatomic,strong) NSMutableDictionary *draft;
@property(nonatomic,copy) NSDictionary *tab;
@property(nonatomic) BOOL on, busy;
@property(nonatomic) NSUInteger importTicket;
@end
@implementation FQGIChooser
- (void)viewDidLoad {[super viewDidLoad];self.title=[_tab[@"title"] stringByAppendingString:@"图标"];self.tableView.rowHeight=54;}
- (NSString *)currentKey{return slot(_tab,_on);}
- (void)setChoice:(id)value {
    if(value)fgSetIcon(_draft,self.currentKey,value);
    else {[_draft removeObjectForKey:self.currentKey];[_draft removeObjectForKey:nameSlot(_tab[@"title"],_on)];}
    [self.tableView reloadData];
}
- (void)stateChanged:(UISegmentedControl *)control {_on=control.selectedSegmentIndex==1;[self.tableView reloadData];}
- (void)symbolTapped:(UIButton *)sender {if(sender.tag>=0&&(NSUInteger)sender.tag<catalog().count)[self setChoice:catalog()[sender.tag]];}
- (void)enterName {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"系统符号名称" message:@"输入当前 iOS 支持的 SF Symbol，例如 book.closed。" preferredStyle:UIAlertControllerStyleAlert];
    id old=imageChoice(_draft,_tab,_on);
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"book.closed";f.autocapitalizationType=UITextAutocapitalizationTypeNone;f.autocorrectionType=UITextAutocorrectionTypeNo;if([old isKindOfClass:NSString.class])f.text=old;}];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak UIAlertController *weakAlert=a;
    [a addAction:[UIAlertAction actionWithTitle:@"使用" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        NSString *v=[weakAlert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if(symbol(v,self.on))[self setChoice:v];
        else dispatch_after(dispatch_time(DISPATCH_TIME_NOW,350000000),dispatch_get_main_queue(),^{note(self,@"未找到这个符号",@"请检查拼写，或从下方图标中选择。");});
    }]];[self presentViewController:a animated:YES completion:nil];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if(!self.navigationController || self.isMovingFromParentViewController || self.navigationController.isBeingDismissed){
        _importTicket++;_busy=NO;self.tableView.userInteractionEnabled=YES;
    }
}
- (void)receive:(NSData *)data key:(NSString *)key ticket:(NSUInteger)ticket {
    BOOL visible=self.navigationController.topViewController==self && !self.navigationController.isBeingDismissed;
    if(!fgFreshImport(ticket,_importTicket,_busy,visible)){
        if(ticket==_importTicket){_busy=NO;self.tableView.userInteractionEnabled=YES;}
        return;
    }
    _busy=NO;self.tableView.userInteractionEnabled=YES;
    if(fgChoiceLength(data.length,1)){fgSetIcon(_draft,key,data);[self.tableView reloadData];}
    else note(self,@"图片读取失败",@"请选择可在本机打开的 PNG、JPEG 或 HEIC 图片。");
}
- (NSUInteger)startImport {
    self.busy=YES;self.tableView.userInteractionEnabled=NO;return ++_importTicket;
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider=results.firstObject.itemProvider;NSString *key=self.currentKey;
    [picker dismissViewControllerAnimated:YES completion:^{
        if(!provider || self.navigationController.topViewController!=self)return;
        NSUInteger ticket=[self startImport];
        [provider loadFileRepresentationForTypeIdentifier:@"public.image" completionHandler:^(NSURL *url,NSError *err){
            @autoreleasepool {UIImage *image=thumbnail(url);NSData *png=image?UIImagePNGRepresentation(image):nil;
                dispatch_async(dispatch_get_main_queue(),^{[self receive:png key:key ticket:ticket];});}
        }];
    }];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url=urls.firstObject;if(!url)return;NSString *key=self.currentKey;NSUInteger ticket=[self startImport];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        @autoreleasepool {BOOL access=[url startAccessingSecurityScopedResource];UIImage *image=thumbnail(url);
            if(access)[url stopAccessingSecurityScopedResource];NSData *png=image?UIImagePNGRepresentation(image):nil;
            dispatch_async(dispatch_get_main_queue(),^{[self receive:png key:key ticket:ticket];});}
    });
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv{return 4;}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s{return s==0?2:s==1?3:s==2?(NSInteger)((catalog().count+4)/5):1;}
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s{return @[@"编辑状态",@"自定义",@"常用符号",@""][s];}
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s{
    if(s==0)return @"选中图标默认跟随常态。符号优先使用填充样式，图片保留原色。";
    if(s==1)return @"透明底、正方形图片效果更好。仅在本机保存缩略图。";
    return nil;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)p {
    NSInteger s=p.section,r=p.row;id value=imageChoice(_draft,_tab,_on);
    if(s==0){
        if(!r)return segments(@[@"常态",@"选中"],_on,self,@selector(stateChanged:),@"图标状态");
        NSString *name=[value isKindOfClass:NSString.class]?value:(value?@"自选图片":(_on?@"跟随常态":@"自动匹配"));
        UITableViewCell *c=row(_tab[@"title"],name,nil);c.selectionStyle=UITableViewCellSelectionStyleNone;
        c.imageView.image=colored(art(_draft,_tab,_on),_on?UIColor.systemBlueColor:UIColor.labelColor);return c;
    }
    if(s==1){
        UITableViewCell *c=row(@[@"从相册选择",@"从文件选择",@"输入符号名称"][r],nil,@[@"photo",@"folder",@"textformat"][r]);c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;return c;
    }
    if(s==2){
        UITableViewCell *c=row(nil,nil,nil);c.selectionStyle=UITableViewCellSelectionStyleNone;
        UIStackView *stack=[[UIStackView alloc] initWithFrame:CGRectZero];
        stack.distribution=UIStackViewDistributionFillEqually;pin(stack,c.contentView,8,3);stack.spacing=5;
        for(NSInteger j=0;j<5;j++){
            NSInteger idx=5*r+j;if(idx>=(NSInteger)catalog().count){[stack addArrangedSubview:[UIView new]];continue;}
            NSString *sym=catalog()[idx];UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=idx;b.accessibilityLabel=sym;
            [b setImage:symbol(sym,_on) forState:UIControlStateNormal];b.layer.cornerRadius=12;
            BOOL marked=[value isEqual:sym];b.tintColor=marked?UIColor.whiteColor:UIColor.labelColor;
            if(marked){b.backgroundColor=UIColor.systemBlueColor;b.accessibilityTraits|=UIAccessibilityTraitSelected;}
            [b addTarget:self action:@selector(symbolTapped:) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:b];
        }return c;
    }
    UITableViewCell *c=row(_on?@"恢复跟随常态":@"恢复自动匹配",nil,@"arrow.counterclockwise");c.textLabel.textColor=UIColor.systemBlueColor;return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)p {
    [tv deselectRowAtIndexPath:p animated:YES];if(_busy)return;
    if(p.section==3){[self setChoice:nil];return;}if(p.section!=1)return;
    if(p.row==0){
        PHPickerConfiguration *config=[[PHPickerConfiguration alloc] init];config.filter=PHPickerFilter.imagesFilter;config.selectionLimit=1;
        PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:config];picker.delegate=self;
        [self presentViewController:picker animated:YES completion:nil];
    }else if(p.row==1){
        UIDocumentPickerViewController *picker=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[[UTType typeWithIdentifier:@"public.image"]] asCopy:YES];
        picker.delegate=self;picker.allowsMultipleSelection=NO;[self presentViewController:picker animated:YES completion:nil];
    }else [self enterName];
}
@end

@interface FQGILensStrip : UIStackView
@property(nonatomic) NSInteger originIndex;
@end
@implementation FQGILensStrip
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
    if([gesture isKindOfClass:UIPanGestureRecognizer.class]){
        CGPoint d=[(UIPanGestureRecognizer *)gesture translationInView:self];
        if(!fgLensHorizontal(d.x,d.y))return NO;
    }
    return [super gestureRecognizerShouldBegin:gesture];
}
@end

@interface FQGIPanel : UITableViewController
@property(nonatomic,copy) NSArray *tabs;
@property(nonatomic,strong) NSMutableDictionary *draft;
@property(nonatomic) NSInteger selected;
@property(nonatomic,copy) NSString *status;
#ifdef FN_SOURCE_TARGET
@property(nonatomic) FGHostMode hostDraft;
@property(nonatomic,copy) NSString *hostStatus;
#endif
@end
@implementation FQGIPanel
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"𝒴𝓊ℳℯ𝓃ℊ · 导航图标";self.tableView.rowHeight=54;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"取消" style:UIBarButtonItemStylePlain target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
}
- (void)viewWillAppear:(BOOL)animated{[super viewWillAppear:animated];[self.tableView reloadData];}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    endLaunch(FGLaunchEditor);
}
- (void)cancel{[self.navigationController dismissViewControllerAnimated:YES completion:nil];}
#ifdef FN_SOURCE_TARGET
- (void)hostChanged:(UISegmentedControl *)ctl {
    NSInteger i=ctl.selectedSegmentIndex;
    if(i<FGHostOff || i>FGHostNative)return;
    self.hostDraft=(FGHostMode)i;
    [self.tableView reloadData];
}
#endif
- (void)save {
    saved=fgSaveIcons(NSUserDefaults.standardUserDefaults,_draft);revision++;
#ifdef FN_SOURCE_TARGET
    NSUserDefaults *store=NSUserDefaults.standardUserDefaults;
    [store setBool:self.hostDraft==FGHostNative forKey:nativeKey];
    [store setBool:self.hostDraft==FGHostClassic forKey:classicKey];
#endif
    for(UIView *bar in bars.allObjects)scheduleBar(bar);
    for(UIView *v in previews.allObjects)updateEntry(v);
    for(FQGISettingsEntry *entry in entries.allObjects)[entry refreshMode];
    [self cancel];
}
- (void)modeChanged:(UISegmentedControl *)ctl {_draft[@"mode"]=@(ctl.selectedSegmentIndex);[self.tableView reloadData];}
- (void)sizeChanged:(UISegmentedControl *)ctl {_draft[@"size"]=@(ctl.selectedSegmentIndex);[self.tableView reloadData];}
- (void)showIndex:(NSInteger)index inStrip:(FQGILensStrip *)line {
    if(index==_selected || index<0 || (NSUInteger)index>=_tabs.count || line.arrangedSubviews.count!=_tabs.count)return;
    NSInteger previous=_selected;
    _selected=index;
    for(UIView *button in line.arrangedSubviews){
        if(button.tag!=previous && button.tag!=index)continue;
        BOOL on=fgIconOn(button.tag,index);
        button.backgroundColor=on?[UIColor.systemBlueColor colorWithAlphaComponent:.12]:UIColor.clearColor;
        if(on)button.accessibilityTraits|=UIAccessibilityTraitSelected;
        else button.accessibilityTraits&=~UIAccessibilityTraitSelected;
        for(UIView *part in button.subviews)if([part isKindOfClass:FQGIGlyph.class])
            [(FQGIGlyph *)part configure:_tabs[button.tag] prefs:_draft on:on
                color:on?UIColor.systemBlueColor:UIColor.labelColor font:14 live:NO];
    }
}
- (void)previewAt:(UIButton *)b {
    if([b.superview isKindOfClass:FQGILensStrip.class])
        [self showIndex:b.tag inStrip:(FQGILensStrip *)b.superview];
}
- (void)panPreview:(UIPanGestureRecognizer *)pan {
    FQGILensStrip *line=(FQGILensStrip *)pan.view;
    switch(pan.state){
        case UIGestureRecognizerStateBegan: line.originIndex=_selected;break;
        case UIGestureRecognizerStateChanged:
        case UIGestureRecognizerStateEnded: break;
        case UIGestureRecognizerStateCancelled: [self showIndex:line.originIndex inStrip:line];return;
        default:return;
    }
    BOOL rtl=line.effectiveUserInterfaceLayoutDirection==UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat x=[pan locationInView:line].x-CGRectGetMinX(line.bounds);
    int count=(int)_tabs.count;
    if(count<2 || count>10)return;
    FGLensSlot slots[10]={0};
    BOOL measured=NO;
    for(UIView *button in line.arrangedSubviews){
        NSInteger i=button.tag;
        if(i<0 || i>=count || button.hidden || button.bounds.size.width<=0)continue;
        CGRect frame=[button convertRect:button.bounds toView:line];
        slots[i]=(FGLensSlot){CGRectGetMinX(frame)-CGRectGetMinX(line.bounds),CGRectGetWidth(frame)};
        measured=YES;
    }
    int index=measured?fgMeasuredIndex(slots,count,x,(int)_selected):
        fgLensIndex(CGRectGetWidth(line.bounds),count,x,rtl,(int)_selected);
    [self showIndex:index inStrip:line];
}
- (void)reset {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"恢复默认图标？" message:@"清空所有自定义图标并恢复图文模式。点完成后保存。" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"恢复" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){[self.draft removeAllObjects];[self.tableView reloadData];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv{return 4;}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s{
#ifdef FN_SOURCE_TARGET
    if(s==1)return 3;
#endif
    return s==1?2:s==2?(NSInteger)_tabs.count:1;
}
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s{
#ifdef FN_SOURCE_TARGET
    if(s==1)return @"显示方式、图标大小与底栏适配";
#endif
    return @[@"效果预览 · 点按或横滑切换",@"显示方式与图标大小",@"逐项设置",@""][s];}
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s{
    if(s==0)return _status;
#ifdef FN_SOURCE_TARGET
    if(s==1){
        NSString *hint=self.hostDraft==FGHostOff?@"关闭仅停用底栏适配，保留图标配置。":
            modeOf(_draft)==FGOriginal?@"「原样」会暂停底栏适配，已选模式将保留。":
            self.hostDraft==FGHostClassic?@"经典镜片：双指横滑切换标签。":@"原生底栏：使用系统标签栏。";
        return [NSString stringWithFormat:@"%@ 点「完成」保存。\n打开时：%@",hint,self.hostStatus];
    }
#else
    if(s==1)return @"原样沿用番茄净化的布局。图标按标签保存，换序后仍会跟随原标签。";
#endif
    if(s==2)return @"每个标签可单独设置常态和选中图标。点右上角「完成」保存。";
    return nil;
}
- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)p{return p.section==0?78:54;}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)p {
    NSInteger s=p.section,r=p.row;
    if(s==0){
        UITableViewCell *c=row(nil,nil,nil);c.selectionStyle=UITableViewCellSelectionStyleNone;
        if(modeOf(_draft)==FGOriginal){c.textLabel.text=@"跟随插件原有样式";c.textLabel.textAlignment=NSTextAlignmentCenter;return c;}
        FQGILensStrip *line=[[FQGILensStrip alloc] initWithFrame:CGRectZero];
        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panPreview:)];
        pan.maximumNumberOfTouches=1;
        [line addGestureRecognizer:pan];
        [tv.panGestureRecognizer requireGestureRecognizerToFail:pan];
        line.distribution=UIStackViewDistributionFillEqually;pin(line,c.contentView,8,10);
        for(NSUInteger i=0;i<_tabs.count;i++){
            BOOL on=fgIconOn(i,_selected);UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=i;b.accessibilityLabel=_tabs[i][@"title"];
            b.frame=CGRectMake(0,0,52,56);b.layer.cornerRadius=22;b.clipsToBounds=YES;
            if(on){b.backgroundColor=[UIColor.systemBlueColor colorWithAlphaComponent:.12];b.accessibilityTraits|=UIAccessibilityTraitSelected;}
            [b addTarget:self action:@selector(previewAt:) forControlEvents:UIControlEventTouchUpInside];[line addArrangedSubview:b];
            FQGIGlyph *g=[[FQGIGlyph alloc] initWithFrame:b.bounds];g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            [g configure:_tabs[i] prefs:_draft on:on color:on?UIColor.systemBlueColor:UIColor.labelColor font:14 live:NO];[b addSubview:g];
        }return c;
    }
    if(s==1){if(!r)return segments(modes(),modeOf(_draft),self,@selector(modeChanged:),@"显示方式");
#ifdef FN_SOURCE_TARGET
        if(r==2)return segments(@[@"关闭",@"经典镜片",@"原生底栏"],self.hostDraft,self,@selector(hostChanged:),@"底栏适配");
#endif
        return segments(@[@"小",@"标准",@"大"],sizeOf(_draft),self,@selector(sizeChanged:),@"图标大小");}
    if(s==2){
        NSDictionary *tab=_tabs[r];id v=imageChoice(_draft,tab,NO),on=imageChoice(_draft,tab,YES);
        NSString *status=on?@"已设选中图标":choiceLabel(v);
        UITableViewCell *c=row(tab[@"title"],status,nil);c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        c.imageView.image=colored(art(_draft,tab,NO),UIColor.labelColor);return c;
    }
    UITableViewCell *c=row(@"恢复全部默认图标",nil,nil);c.textLabel.textAlignment=NSTextAlignmentCenter;c.textLabel.textColor=UIColor.systemRedColor;return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)p {
    [tv deselectRowAtIndexPath:p animated:YES];
    if(p.section==3){[self reset];return;}
    if(p.section!=2)return;_selected=p.row;
    FQGIChooser *picker=[[FQGIChooser alloc] initWithStyle:UITableViewStyleInsetGrouped];picker.tab=_tabs[p.row];picker.draft=_draft;
    [self.navigationController pushViewController:picker animated:YES];
}
@end

// A sheet can be opened after the app has detached its tab bar from the current window.
// Remember titles and stable item IDs only; never retain the host controller or its tabs.
static __weak UINavigationController *openNav;
static void openEditor(UIView *source,NSString *origin){
    if(!source.window||openNav.presentingViewController)return;
    UIResponder *p=source;while(p&&![p isKindOfClass:UIViewController.class])p=p.nextResponder;
    UIViewController *host=(UIViewController *)p?:frontController(source.window);
    NSString *footer=footerStatus(host);
    while(host.presentedViewController)host=host.presentedViewController;
    if(!host||host.isBeingDismissed||[host isKindOfClass:UIAlertController.class])return;
    NSArray *tabs=nil;UIView *observed=nil;
#ifdef FN_SOURCE_TARGET
    UIView *hostBar=nil;
#endif
    for(UIView *bar in bars.allObjects){
        if(bar.window!=source.window || bar.hidden || bar.alpha<=.01)continue;
        BOOL obscured=NO;
        for(UIView *parent=bar.superview;parent;parent=parent.superview)
            if(parent.hidden || parent.alpha<=.01){obscured=YES;break;}
        if(obscured)continue;
#ifdef FN_SOURCE_TARGET
        if(kind(bar,@"SSTabBar"))hostBar=bar;
#endif
        NSArray *found=readTabs(bar);if(!found.count)continue;
        if(!observed||nativeBar(bar)){observed=bar;tabs=found;}
    }
    tabs=tabs?:windowTabs(source.window);
    FQGIPanel *page=[[FQGIPanel alloc] initWithStyle:UITableViewStyleInsetGrouped];
#ifdef FN_SOURCE_TARGET
    page.hostDraft=savedHostMode();
    if(nativeBar(observed) && kind(observed.superview,@"SSTabBar"))hostBar=observed.superview;
    page.hostStatus=page.hostDraft==FGHostOff?@"底栏适配已关闭":
        modeOf(saved)==FGOriginal?@"原样模式，适配已暂停":
        hostBar?FNHomeStatus(hostBar):@"未看到首页底栏，请回首页再打开";
#endif
    NSString *tabStatus;
    if(!tabs.count){
        NSMutableArray *presets=[NSMutableArray array];
        for(NSString *name in @[@"书城",@"短剧",@"福利",@"书架",@"我的"])
            [presets addObject:@{@"id":[@"title." stringByAppendingString:name],@"title":name}];
        tabs=presets;
        tabStatus=@"尚未读取首页底栏。可按名称预设图标，返回首页后再打开以查看实际标签。";
    }else{
        NSString *sourceName=!observed?@"上次读取":nativeBar(observed)?@"原生玻璃":hasGlass(observed)?@"经典玻璃":@"首页底栏";
        tabStatus=[NSString stringWithFormat:@"%@ · 已识别 %ld 个标签",sourceName,(long)tabs.count];
    }
    NSString *entry=footer?[NSString stringWithFormat:@"%@ · %@",origin,footer]:origin;
    NSString *settingsStatus=sawAdjustRow?@"已识别参数行":sawPluginLink?@"已识别番茄净化行":
        sawSettingsPage?@"收到设置页回调，尚未识别目标行":@"尚未收到设置页回调";
    page.status=[NSString stringWithFormat:@"%@ · %@\n%@\n%@",FGVersion,entry,settingsStatus,tabStatus];
    page.tabs=tabs;page.draft=[saved mutableCopy];
    NSInteger selected=resolveSelection(observed,tabs,source.window);
    page.selected=selected<0?0:selected;
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:page];
    nav.modalPresentationStyle=UIModalPresentationPageSheet;openNav=nav;
    [host presentViewController:nav animated:YES completion:nil];
}
static void updateEntry(UIView *v){
    if(!v||v.bounds.size.width<120||v.bounds.size.height<70)return;
    UIButton *b=objc_getAssociatedObject(v,&kEntry);
    if(!b){
        [previews addObject:v];v.userInteractionEnabled=YES;v.isAccessibilityElement=NO;
        b=[UIButton buttonWithType:UIButtonTypeSystem];b.accessibilityLabel=@"图标设置";
        b.backgroundColor=[UIColor.secondarySystemGroupedBackgroundColor colorWithAlphaComponent:.96];
        b.layer.cornerRadius=18;b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        [b setImage:[UIImage systemImageNamed:@"square.grid.2x2"] forState:UIControlStateNormal];
        [b addTarget:FQGIShortcut.class action:@selector(preview:) forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(v,&kEntry,b,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if(b.superview!=v)[v addSubview:b];
    NSString *title=[NSString stringWithFormat:@"  图标设置 · %@",modes()[modeOf(saved)]];
    if(![b.currentTitle isEqualToString:title])[b setTitle:title forState:UIControlStateNormal];
    CGFloat w=fgMin(150,v.bounds.size.width-22);place(b,CGRectMake(v.bounds.size.width-w-11,10,w,40));
}

#pragma mark - Local integration after fanqiefn has installed its own layout callbacks
// One original IMP per class/selector. When a method is inherited, add a local override only.
typedef void (*FGVoid)(id,SEL);
typedef void (*FGIndex)(id,SEL,NSInteger);
typedef void (*FGSelect)(id,SEL,id,BOOL);
static FGVoid previewLayout,nativeLayout,legacyLayout,bridgeRefresh,bridgeSync,nativeMoved;
static FGIndex legacyIndex;
static FGSelect legacySelect;
static void (*hostAppeared)(id,SEL,BOOL);
static void (*settingsAppeared)(id,SEL,BOOL);
static FGVoid settingsLayout;
static UITableViewCell *(*settingsCell)(id,SEL,UITableView *,NSIndexPath *);
// This second path handles the real 7.5.1 settings cells independently of
// who owns the table or supplies the original plugin's controller callbacks.
static FGVoid rowLayout,rowMoved,rowReuse;
static void rowDidLayout(UITableViewCell *cell,SEL sel){
    rowLayout(cell,sel);if(cell.window)syncRowButton(cell,nil);
}
static void rowDidMove(UITableViewCell *cell,SEL sel){
    rowMoved(cell,sel);
    if(cell.window)syncRowButton(cell,nil);else removeRowButton(cell);
}
static void rowWillReuse(UITableViewCell *cell,SEL sel){
    removeRowButton(cell);rowReuse(cell,sel);
}
static UITableViewCell *settingsDidBuildCell(UIViewController *vc,SEL sel,UITableView *table,NSIndexPath *path){
    UITableViewCell *cell=settingsCell(vc,sel,table,path);
    FQGIPageState *state=pageState(vc);
    FGRowRole role=syncRowButton(cell,state);
    if(role==FGRowPluginLink || role==FGRowSwitch || role==FGRowAdjust)schedulePageShortcut(vc);
    return cell;
}
static void settingsDidAppear(UIViewController *vc,SEL sel,BOOL animated){
    settingsAppeared(vc,sel,animated);
    sawSettingsPage=YES;
    schedulePageShortcut(vc);
}
static void settingsWillLayout(UIViewController *vc,SEL sel){
    settingsLayout(vc,sel);
    schedulePageShortcut(vc);
}
static void previewDidLayout(UIView *v,SEL s){previewLayout(v,s);updateEntry(v);}
static void nativeDidLayout(UIView *v,SEL s){nativeLayout(v,s);scheduleBar(v);}
static void nativeDidMove(UIView *v,SEL s){
    nativeMoved(v,s);scheduleBar(v);
#ifdef FN_SOURCE_TARGET
    if(!v.window && kind(v.superview,@"SSTabBar"))scheduleBar(v.superview);
#endif
}
static void updateHost(UIView *v){
    scheduleBar(v);
    for(UIView *child in v.subviews)if(nativeBar(child)&&!child.hidden)scheduleBar(child);
}
static void tabControllerAppeared(id<FQGIBarAPI> vc,SEL sel,BOOL animated){
    hostAppeared(vc,sel,animated);
    if(![vc respondsToSelector:@selector(customTabBar)])return;
    UIView *bar=[vc customTabBar];if(kind(bar,@"SSTabBar"))updateHost(bar);
}
static void legacyDidLayout(UIView *v,SEL s){legacyLayout(v,s);updateHost(v);}
static void hostSelectionChanged(UIView *v){
#ifdef FN_SOURCE_TARGET
    FNHomeSelectionChanged(v);
#endif
    updateHost(v);
}
static void changeIndex(UIView *v,SEL s,NSInteger i){legacyIndex(v,s,i);hostSelectionChanged(v);}
static void changeSelection(UIView *v,SEL s,id item,BOOL force){legacySelect(v,s,item,force);hostSelectionChanged(v);}
static void bridgeDidRefresh(id<FQGIBarAPI> v,SEL s){bridgeRefresh(v,s);if([v respondsToSelector:@selector(nativeBar)])scheduleBar([v nativeBar]);}
static void bridgeDidSync(id<FQGIBarAPI> v,SEL s){bridgeSync(v,s);if([v respondsToSelector:@selector(nativeBar)])scheduleBar([v nativeBar]);}
static IMP fgConnect(NSString *cls,NSString *name,const char *args,IMP replacement){
    Class c=NSClassFromString(cls);if(!c)return NULL;
    SEL sel=NSSelectorFromString(name);Method m=class_getInstanceMethod(c,sel);if(!m)return NULL;
    char type[12]={0};method_getReturnType(m,type,sizeof(type));
    if(type[0]!=*args++)return NULL;
    unsigned n=0;while(args[n])n++;
    if(method_getNumberOfArguments(m)!=2+n)return NULL;
    for(unsigned j=0;j<n;j++){
        method_getArgumentType(m,j+2,type,sizeof(type));
        if(type[0]!=args[j]&&!(args[j]=='B'&&type[0]=='c'))return NULL;
    }
    IMP old=method_getImplementation(m);if(!old||old==replacement)return NULL;
    if(!class_addMethod(c,sel,replacement,method_getTypeEncoding(m)))old=method_setImplementation(m,replacement);
    return old;
}
#define FG_ATTACH(out,cls,sel,types,fn) do {if(!out)out=(__typeof__(out))fgConnect(@cls,@sel,types,(IMP)fn);}while(0)
static void install(void){
    FG_ATTACH(rowLayout,"SSSettingTableViewCell","layoutSubviews","v",rowDidLayout);
    FG_ATTACH(rowMoved,"SSSettingTableViewCell","didMoveToWindow","v",rowDidMove);
    FG_ATTACH(rowReuse,"SSSettingTableViewCell","prepareForReuse","v",rowWillReuse);
    FG_ATTACH(settingsAppeared,"SSSettingViewController","viewDidAppear:","vB",settingsDidAppear);
    FG_ATTACH(settingsLayout,"SSSettingViewController","viewWillLayoutSubviews","v",settingsWillLayout);
    FG_ATTACH(settingsCell,"SSSettingViewController","tableView:cellForRowAtIndexPath:","@@@",settingsDidBuildCell);
    FG_ATTACH(baseHeight,"SSSettingViewController","tableView:heightForFooterInSection:","d@q",glassHeight);
    FG_ATTACH(baseFooter,"SSSettingViewController","tableView:viewForFooterInSection:","@@q",glassFooter);
    if(!NSClassFromString(@"FNGlassPreviewView")&&!NSClassFromString(@"FNLegacyGlassView")&&!NSClassFromString(@"FNNativeHomeTabBar"))return;
    FG_ATTACH(previewLayout,"FNGlassPreviewView","layoutSubviews","v",previewDidLayout);
    FG_ATTACH(nativeLayout,"FNNativeHomeTabBar","layoutSubviews","v",nativeDidLayout);
    FG_ATTACH(nativeMoved,"FNNativeHomeTabBar","didMoveToWindow","v",nativeDidMove);
    FG_ATTACH(bridgeRefresh,"FNNativeTabBarBridge","refresh","v",bridgeDidRefresh);
    FG_ATTACH(bridgeSync,"FNNativeTabBarBridge","syncSelection","v",bridgeDidSync);
    FG_ATTACH(hostAppeared,"SSTabBarController","viewDidAppear:","vB",tabControllerAppeared);
    FG_ATTACH(legacyLayout,"SSTabBar","layoutSubviews","v",legacyDidLayout);
    FG_ATTACH(legacyIndex,"SSTabBar","setSelectIndex:","vq",changeIndex);
    FG_ATTACH(legacySelect,"SSTabBar","setSelectedItem:forceSyncAppearance:","v@B",changeSelection);
}
#pragma mark - Standalone foreground entry
// Limited to the application's own normal key window. No changes to the system
// window, no screen-wide gesture and no dependency on any settings table class.
static FGLaunchState launchState;
static __weak UIView *launchView;

static UIViewController *frontController(UIWindow *window){
    UIViewController *vc=window.rootViewController;
    for(int depth=0;vc && depth<20;depth++){
        UIViewController *next=vc.presentedViewController;
        if(!next && [vc isKindOfClass:UINavigationController.class])
            next=((UINavigationController *)vc).visibleViewController;
        if(!next && [vc isKindOfClass:UITabBarController.class])
            next=((UITabBarController *)vc).selectedViewController;
        if(!next || next==vc)break;
        vc=next;
    }
    if(vc.isBeingDismissed || vc.isBeingPresented || [vc isKindOfClass:UIAlertController.class] ||
       [vc isKindOfClass:PHPickerViewController.class] || [vc isKindOfClass:UIDocumentPickerViewController.class])return nil;
    return vc.viewIfLoaded.window==window?vc:nil;
}
static BOOL usableWindow(UIWindow *window){
    return window.isKeyWindow && window.windowLevel==UIWindowLevelNormal && !window.hidden &&
        window.alpha>.01 && CGRectGetWidth(window.bounds)>=260 && CGRectGetHeight(window.bounds)>=220 &&
        frontController(window)!=nil;
}
static UIWindow *foregroundWindow(void){
    UIApplication *app=UIApplication.sharedApplication;
    if(app.applicationState!=UIApplicationStateActive)return nil;
    for(UIScene *scene in app.connectedScenes){
        if(![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive)continue;
        UIWindow *window=((UIWindowScene *)scene).keyWindow;
        if(usableWindow(window))return window;
    }
    UIWindow *legacy=app.keyWindow;
    return !legacy.windowScene && usableWindow(legacy)?legacy:nil;
}
static void endLaunch(FGLaunchEvent event){
    fgEndLaunch(&launchState,event);
    [launchView removeFromSuperview];launchView=nil;
}

@interface FQGIForeground : NSObject
+ (void)fqgiStartUI;
@end
@implementation FQGIForeground
+ (void)load {
    // Only enqueue work here; UIKit, observers and preferences run on main.
    dispatch_async(dispatch_get_main_queue(),^{[FQGIForeground fqgiStartUI];});
}
+ (void)open:(UIButton *)button {
    if(button.window!=foregroundWindow())return;
    openEditor(button,@"启动按钮");
}
+ (void)close:(UIButton *)sender {endLaunch(FGLaunchClose);}
+ (void)showInWindow:(UIWindow *)window {
    UIView *card=[[UIView alloc] initWithFrame:CGRectZero];
    card.translatesAutoresizingMaskIntoConstraints=NO;
    card.backgroundColor=[UIColor colorWithRed:.79 green:.255 blue:.035 alpha:1];
    card.layer.cornerRadius=23;card.layer.shadowColor=UIColor.blackColor.CGColor;
    card.layer.shadowOpacity=.17;card.layer.shadowOffset=CGSizeMake(0,3);card.layer.shadowRadius=8;
    UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];
    button.frame=CGRectMake(0,0,194,46);button.tintColor=UIColor.whiteColor;
    button.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    button.titleLabel.adjustsFontSizeToFitWidth=YES;
    button.accessibilityIdentifier=@"FQGlassIcons.launch";
    button.accessibilityLabel=[NSString stringWithFormat:@"打开 YuMeng 导航图标设置，版本 %@",FGVersion];
    [button setImage:[UIImage systemImageNamed:@"square.grid.2x2.fill"] forState:UIControlStateNormal];
    [button setTitle:@"  𝒴𝓊ℳℯ𝓃ℊ · 图标设置" forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [button addTarget:self action:@selector(open:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:button];
    UIButton *close=[UIButton buttonWithType:UIButtonTypeSystem];
    close.frame=CGRectMake(194,0,46,46);close.tintColor=UIColor.whiteColor;
    close.accessibilityLabel=@"关闭提示，重启应用后恢复";
    [close setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    [close addTarget:self action:@selector(close:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:close];
    [window addSubview:card];launchView=card;
    UILayoutGuide *safe=window.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [card.widthAnchor constraintEqualToConstant:240], [card.heightAnchor constraintEqualToConstant:46],
        [card.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [card.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-86]]];
#ifndef FN_SOURCE_TARGET
    __weak UIView *displayed=card;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,FGLaunchSeconds*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if(displayed && displayed==launchView){[displayed removeFromSuperview];launchView=nil;}
    });
#endif
}
+ (void)tryLaunch:(unsigned)ticket attempt:(unsigned)attempt {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,1*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        UIWindow *window=foregroundWindow();
        BOOL ready=window && !openNav.presentingViewController;
        FGLaunchAction action=fgCheckLaunch(&launchState,ticket,attempt,ready);
        if(action==FGLaunchRetry)[self tryLaunch:ticket attempt:attempt+1];
        else if(action==FGLaunchShow)[self showInWindow:window];
    });
}
+ (void)windowReady:(NSNotification *)note {
#ifdef FN_SOURCE_TARGET
    if(launchView && launchView.window!=foregroundWindow())endLaunch(FGLaunchBackground);
#endif
    unsigned ticket=fgQueueLaunch(&launchState);
    if(ticket)[self tryLaunch:ticket attempt:0];
}
+ (void)background:(NSNotification *)note {endLaunch(FGLaunchBackground);}
+ (void)active:(NSNotification *)note {
    [self windowReady:note];
    install();for(UIView *v in bars.allObjects)scheduleBar(v);
}
+ (void)fqgiStartUI {
    NSBundle *bundle=NSBundle.mainBundle;
    if(![bundle.bundleIdentifier isEqualToString:@"com.dragon.read"])return;
    // One owner for the whole app, even if a package is selected twice.
    if(objc_getAssociatedObject(bundle,_cmd))return;
    objc_setAssociatedObject(bundle,_cmd,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    bars=[NSHashTable weakObjectsHashTable];previews=[NSHashTable weakObjectsHashTable];entries=[NSHashTable weakObjectsHashTable];
    saved=fgLoadIcons(NSUserDefaults.standardUserDefaults);revision=1;
    NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(active:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(windowReady:) name:UISceneDidActivateNotification object:nil];
    [center addObserver:self selector:@selector(windowReady:) name:UIWindowDidBecomeKeyNotification object:nil];
    [center addObserver:self selector:@selector(background:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [self active:nil];
    NSLog(@"[FQGI] %@ 启动：行按钮=%d 页面=%d 布局=%d 行=%d 页脚=%d 预览=%d",FGVersion,
          rowLayout && rowMoved,settingsAppeared!=NULL,settingsLayout!=NULL,settingsCell!=NULL,baseHeight && baseFooter,previewLayout!=NULL);
}
@end
