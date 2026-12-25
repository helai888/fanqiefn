// fanqiefn integrated entry: loads the original core and adds navigation-icon settings.
#ifndef FG_PORTABLE
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#endif
#import "Metrics.h"
#import "NavigationRules.h"

static NSString *const FGKey = @"local.fq.glassicons.preferences.v1";
static NSString *const FGVersion = @"3.5.3.2";
static char kSurface,kQueued,kEntry,kGesture,kControllerEntry;
@class FQGISettingsEntry;
static NSHashTable<UIView *> *bars, *previews;
static NSHashTable<FQGISettingsEntry *> *entries;
static NSDictionary *saved;
static NSArray *lastTabs;
static NSUInteger revision;
static void scheduleBar(UIView *bar);
static void updateEntry(UIView *preview);
static void openEditor(UIView *source,NSString *origin);

// The integrated package keeps the original tweak as a private core dylib.
// Loading it by a distinct install name preserves all original behavior while
// letting this wrapper add the navigation-icon feature in the same package.
static void loadOriginalPlugin(void){
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        void *handle=dlopen("@loader_path/fanqie3x.dylib",RTLD_NOW|RTLD_GLOBAL);
        if(!handle){
            const char *reason=dlerror();
            NSLog(@"[fanqiefn] core load failed: %s",reason?reason:"unknown error");
        }
    });
}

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
static int option(NSDictionary *prefs,NSString *key,int count,int def){
    id v=prefs[key]; return [v isKindOfClass:NSNumber.class]?fgOption([v integerValue],count,def):def;
}
static int modeOf(NSDictionary *prefs){return option(prefs,@"mode",4,FGBoth);}
static int sizeOf(NSDictionary *prefs){return option(prefs,@"size",3,1);}
static NSString *slot(NSDictionary *tab,BOOL on){return [tab[@"id"] stringByAppendingString:on?@".selected":@".normal"];}
// A cold start may reach settings before the tab controller is on screen.
// A named preset is a secondary lookup; concrete item IDs always win.
static NSString *nameSlot(NSString *name,BOOL on){
    return [NSString stringWithFormat:@"title.%@.%@",name,on?@"selected":@"normal"];
}
static id imageChoice(NSDictionary *prefs,NSDictionary *tab,BOOL on){
    return prefs[slot(tab,on)]?:prefs[nameSlot(tab[@"title"],on)];
}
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
    NSMutableArray *tabs=[NSMutableArray array];NSMutableSet *seen=[NSMutableSet set];
    for(id<FQGIBarAPI> item in items){
        if(![item respondsToSelector:@selector(title)])return nil;
        NSString *name=[item title];if(![name isKindOfClass:NSString.class])name=@"";
        NSString *key;
        if(native&&[item isKindOfClass:UITabBarItem.class])key=[NSString stringWithFormat:@"t%ld",(long)((UITabBarItem *)item).tag];
        else if([item respondsToSelector:@selector(type)])key=[NSString stringWithFormat:@"t%d",[item type]];
        else key=[@"title." stringByAppendingString:name];
        if([seen containsObject:key])key=[key stringByAppendingString:name];
        if([seen containsObject:key])return nil;
        [seen addObject:key];[tabs addObject:@{@"id":key,@"title":displayName(name,tabs.count)}];
    }
    return [tabs copy];
}
static UIImage *symbol(NSString *s,BOOL on){
    if(![s isKindOfClass:NSString.class]||!s.length||s.length>120)return nil;
    UIImageSymbolConfiguration *config=[UIImageSymbolConfiguration configurationWithPointSize:22 weight:on?UIImageSymbolWeightSemibold:UIImageSymbolWeightRegular];
    return [UIImage systemImageNamed:s withConfiguration:config];
}
static UIImage *art(NSDictionary *prefs,NSDictionary *tab,BOOL on){
    id normal=imageChoice(prefs,tab,NO), choice=on?imageChoice(prefs,tab,YES):normal;
    BOOL autoFill=on&&!choice;
    if(!choice)choice=normal;
    if([choice isKindOfClass:NSData.class]&&[choice length]<=65536){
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
    if(m.version!=revision){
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
static BOOL hasGlass(UIView *bar){
    if(nativeBar(bar))return YES;
    if(!kind(bar,@"SSTabBar"))return NO;
    for(UIView *v in bar.subviews)if(nativeBar(v)&&!v.hidden)return NO;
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
static void drawBar(UIView *bar){
    if(bar.hidden){clean(bar);return;}
    NSArray *tabs=readTabs(bar);if(!tabs.count){clean(bar);return;}
    if(![lastTabs isEqual:tabs])lastTabs=tabs;
    if(modeOf(saved)==FGOriginal){clean(bar);return;}
    BOOL native=nativeBar(bar);CGSize box=bar.bounds.size;
    NSArray *models=[(id<FQGIBarAPI>)bar items];if(models.count!=tabs.count){clean(bar);return;}
    if(box.width<120||box.height<24||box.height>box.width*.62){clean(bar);return;}
    CGFloat unit=box.width/tabs.count;NSInteger sel=-1;
    NSArray *buttons=nil;NSMutableArray *allLabels=[NSMutableArray array], *allImages=[NSMutableArray array];
    if(native){
        UITabBar *tb=(UITabBar *)bar;sel=[tb.items indexOfObjectIdenticalTo:tb.selectedItem];
        findParts(tb,allLabels,allImages,14);
    }else{
        if(![bar respondsToSelector:@selector(tabBarButtons)]||![bar respondsToSelector:@selector(selectIndex)]){clean(bar);return;}
        buttons=[(id<FQGIBarAPI>)bar tabBarButtons];sel=[(id<FQGIBarAPI>)bar selectIndex];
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
            for(UILabel *lab in allLabels){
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
        [mute unionSet:parts];BOOL on=(NSInteger)i==sel;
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
+ (void)preview:(UIButton *)b;
@end
@implementation FQGIShortcut
+ (void)tap:(UITapGestureRecognizer *)r {if(hasGlass(r.view))openEditor(r.view,@"底栏手势");}
+ (void)entry:(UIButton *)b {openEditor(b,@"分组页脚");}
+ (void)preview:(UIButton *)b {openEditor(b,@"参数预览");}
@end
static void updateBar(UIView *bar){
    if(!bar)return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
        BOOL active=bar.window&&hasGlass(bar);
        UITapGestureRecognizer *r=objc_getAssociatedObject(bar,&kGesture);
        if(active&&!r){
            r=[[UITapGestureRecognizer alloc] initWithTarget:FQGIShortcut.class action:@selector(tap:)];
            r.numberOfTouchesRequired=2;r.cancelsTouchesInView=NO;r.delaysTouchesEnded=NO;
            [bar addGestureRecognizer:r];objc_setAssociatedObject(bar,&kGesture,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if(!active&&bar.window&&!lastTabs.count){NSArray *initial=readTabs(bar);if(initial.count)lastTabs=initial;}
        if(!active&&r){[bar removeGestureRecognizer:r];objc_setAssociatedObject(bar,&kGesture,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
        if(active)drawBar(bar);else clean(bar);
    } @catch(NSException *ex) {clean(bar);} @finally {[CATransaction commit];}
}
static void scheduleBar(UIView *bar){
    if(!bar||objc_getAssociatedObject(bar,&kQueued))return;
    objc_setAssociatedObject(bar,&kQueued,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weak=bar;
    dispatch_async(dispatch_get_main_queue(),^{
        UIView *b=weak;if(!b)return;[bars addObject:b];updateBar(b);
        objc_setAssociatedObject(b,&kQueued,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
}

#pragma mark - Main settings page
@protocol FQGISettingsAPI <NSObject>
- (NSArray *)cellItemsArrs;
- (UITableView *)tableView;
@end

// Per-controller state, not a shared button on a window or on UINavigationBar.
// Page identity and the optional section footer are deliberately independent.
@interface FQGIPageState : NSObject
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,weak) UITableView *headerTable, *matchedTable;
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
        state=[FQGIPageState new];state.owner=vc;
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

static BOOL isPluginPage(FQGIPageState *state,UILabel *customTitle,UITableView *table){
    UIViewController *vc=state.owner;
    BOOL title=customTitle!=nil || titleEquals(vc.title,@"番茄净化") ||
        titleEquals(vc.navigationItem.title,@"番茄净化") || findLabel(vc.navigationItem.titleView,@"番茄净化",5)!=nil;
    // Remember a verified pair only for this table. Scrolling one of its rows
    // off screen (e.g. when adding a header) must not remove the shortcut.
    if(table && state.matchedTable==table)return YES;
    NSInteger toggle=-1,adjust=-1;
    if(!title){
        for(UITableViewCell *cell in table.visibleCells){
            NSIndexPath *index=[table indexPathForCell:cell];if(!index)continue;
            if(findLabel(cell,@"启用液态玻璃",6))toggle=index.section;
            if(findLabel(cell,@"液态玻璃参数调节",6))adjust=index.section;
            if(fgPluginPage(0,toggle,adjust)){state.matchedTable=table;break;}
        }
    }
    return fgPluginPage(title,toggle,adjust);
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

typedef CGFloat (*FGFooterHeight)(id,SEL,UITableView *,NSInteger);
typedef UIView *(*FGFooterView)(id,SEL,UITableView *,NSInteger);
static FGFooterHeight baseHeight;
static FGFooterView baseFooter;
static NSString *footerStatus(UIViewController *owner){
    FQGIPageState *state=objc_getAssociatedObject(owner,&kControllerEntry);
    if(!state)return nil;
    if(!baseHeight || !baseFooter)return @"页脚未连接";
    if(state.footerCreated)return @"页脚已生成";
    if(state.sectionMatched)return @"分组已匹配";
    return state.footerCalled?@"分组未匹配":@"页脚未回调";
}
static BOOL isGlassSection(id<FQGISettingsAPI> owner,NSInteger section){
    if(!baseHeight||!baseFooter||section<0||![owner respondsToSelector:@selector(cellItemsArrs)])return NO;
    NSArray *sections=[owner cellItemsArrs];
    if(![sections isKindOfClass:NSArray.class]||(NSUInteger)section>=sections.count)return NO;
    NSArray *rows=sections[section];
    if(![rows isKindOfClass:NSArray.class])return NO;
    BOOL heading=NO,toggle=NO,adjust=NO;
    for(id v in rows){
        if([v isKindOfClass:NSString.class]){
            heading|=titleEquals(v,@"液态玻璃");
            toggle|=titleEquals(v,@"启用液态玻璃");
            adjust|=titleEquals(v,@"液态玻璃参数调节");
            // Accept IDs stored as decimal strings, but not strings with trailing text.
            if(![v isEqualToString:[@( [v integerValue] ) stringValue]])continue;
        }else if(![v isKindOfClass:NSNumber.class])continue;
        switch([v integerValue]){
            case FGGlassHeading:heading=YES;break;
            case FGGlassSwitch:toggle=YES;break;
            case FGGlassAdjust:adjust=YES;break;
        }
    }
    return fgGlassSection(heading,toggle,adjust);
}
static CGFloat glassHeight(id owner,SEL sel,UITableView *tv,NSInteger section){
    FQGIPageState *state=pageState(owner);state.footerCalled=YES;
    if(isGlassSection(owner,section)){state.sectionMatched=YES;return 58;}
    return baseHeight(owner,sel,tv,section);
}
static UIView *glassFooter(id owner,SEL sel,UITableView *tv,NSInteger section){
    FQGIPageState *state=pageState(owner);state.footerCalled=YES;
    if(isGlassSection(owner,section)){
        state.sectionMatched=YES;state.footerCreated=YES;
        return [[FQGISettingsEntry alloc] initWithFrame:CGRectMake(0,0,tv.bounds.size.width,58)];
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
@end
@implementation FQGIChooser
- (void)viewDidLoad {[super viewDidLoad];self.title=[_tab[@"title"] stringByAppendingString:@"图标"];self.tableView.rowHeight=54;}
- (NSString *)currentKey{return slot(_tab,_on);}
- (void)setChoice:(id)value {
    if(value)_draft[self.currentKey]=value;
    else {[_draft removeObjectForKey:self.currentKey];[_draft removeObjectForKey:nameSlot(_tab[@"title"],_on)];}
    if(value&&modeOf(_draft)<FGBoth)_draft[@"mode"]=@(FGBoth);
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
- (void)receive:(NSData *)data key:(NSString *)key {
    _busy=NO;self.tableView.userInteractionEnabled=YES;
    if(data.length>0&&data.length<=65536){_draft[key]=data;if(modeOf(_draft)<FGBoth)_draft[@"mode"]=@(FGBoth);[self.tableView reloadData];}
    else note(self,@"图片读取失败",@"请选择可在本机打开的 PNG、JPEG 或 HEIC 图片。");
}
- (void)startImport {self.busy=YES;self.tableView.userInteractionEnabled=NO;}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider=results.firstObject.itemProvider;NSString *key=self.currentKey;
    [picker dismissViewControllerAnimated:YES completion:^{
        if(!provider)return;[self startImport];
        [provider loadFileRepresentationForTypeIdentifier:@"public.image" completionHandler:^(NSURL *url,NSError *err){
            @autoreleasepool {UIImage *image=thumbnail(url);NSData *png=image?UIImagePNGRepresentation(image):nil;
                dispatch_async(dispatch_get_main_queue(),^{[self receive:png key:key];});}
        }];
    }];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url=urls.firstObject;if(!url)return;NSString *key=self.currentKey;[self startImport];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        @autoreleasepool {BOOL access=[url startAccessingSecurityScopedResource];UIImage *image=thumbnail(url);
            if(access)[url stopAccessingSecurityScopedResource];NSData *png=image?UIImagePNGRepresentation(image):nil;
            dispatch_async(dispatch_get_main_queue(),^{[self receive:png key:key];});}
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

@interface FQGIPanel : UITableViewController
@property(nonatomic,copy) NSArray *tabs;
@property(nonatomic,strong) NSMutableDictionary *draft;
@property(nonatomic) NSInteger selected;
@property(nonatomic,copy) NSString *status;
@end
@implementation FQGIPanel
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"导航图标";self.tableView.rowHeight=54;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"取消" style:UIBarButtonItemStylePlain target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
}
- (void)viewWillAppear:(BOOL)animated{[super viewWillAppear:animated];[self.tableView reloadData];}
- (void)cancel{[self.navigationController dismissViewControllerAnimated:YES completion:nil];}
- (void)save {
    saved=[_draft copy];revision++;
    [NSUserDefaults.standardUserDefaults setObject:saved forKey:FGKey];
    for(UIView *bar in bars.allObjects)scheduleBar(bar);
    for(UIView *v in previews.allObjects)updateEntry(v);
    for(FQGISettingsEntry *entry in entries.allObjects)[entry refreshMode];
    [self cancel];
}
- (void)modeChanged:(UISegmentedControl *)ctl {_draft[@"mode"]=@(ctl.selectedSegmentIndex);[self.tableView reloadData];}
- (void)sizeChanged:(UISegmentedControl *)ctl {_draft[@"size"]=@(ctl.selectedSegmentIndex);[self.tableView reloadData];}
- (void)previewAt:(UIButton *)b {_selected=b.tag;[self.tableView reloadData];}
- (void)reset {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"恢复默认图标？" message:@"清空所有自定义图标并恢复图文模式。点完成后保存。" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"恢复" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){[self.draft removeAllObjects];[self.tableView reloadData];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv{return 4;}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s{return s==1?2:s==2?(NSInteger)_tabs.count:1;}
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s{return @[@"效果预览 · 点按切换",@"显示方式与图标大小",@"逐项设置",@""][s];}
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s{
    if(s==0)return _status;
    if(s==1)return @"原样沿用番茄净化的布局。图标按标签保存，换序后仍会跟随原标签。";
    if(s==2)return @"每个标签可单独设置常态和选中图标。点右上角「完成」保存。";
    return nil;
}
- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)p{return p.section==0?78:54;}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)p {
    NSInteger s=p.section,r=p.row;
    if(s==0){
        UITableViewCell *c=row(nil,nil,nil);c.selectionStyle=UITableViewCellSelectionStyleNone;
        if(modeOf(_draft)==FGOriginal){c.textLabel.text=@"跟随插件原有样式";c.textLabel.textAlignment=NSTextAlignmentCenter;return c;}
        UIStackView *line=[[UIStackView alloc] initWithFrame:CGRectZero];
        line.distribution=UIStackViewDistributionFillEqually;pin(line,c.contentView,8,10);
        for(NSUInteger i=0;i<_tabs.count;i++){
            BOOL on=(NSInteger)i==_selected;UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=i;b.accessibilityLabel=_tabs[i][@"title"];
            b.frame=CGRectMake(0,0,52,56);b.layer.cornerRadius=22;b.clipsToBounds=YES;
            if(on){b.backgroundColor=[UIColor.systemBlueColor colorWithAlphaComponent:.12];b.accessibilityTraits|=UIAccessibilityTraitSelected;}
            [b addTarget:self action:@selector(previewAt:) forControlEvents:UIControlEventTouchUpInside];[line addArrangedSubview:b];
            FQGIGlyph *g=[[FQGIGlyph alloc] initWithFrame:b.bounds];g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            [g configure:_tabs[i] prefs:_draft on:on color:on?UIColor.systemBlueColor:UIColor.labelColor font:14 live:NO];[b addSubview:g];
        }return c;
    }
    if(s==1){if(!r)return segments(modes(),modeOf(_draft),self,@selector(modeChanged:),@"显示方式");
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
    UIViewController *host=(UIViewController *)p?:source.window.rootViewController;
    NSString *footer=footerStatus(host);
    while(host.presentedViewController)host=host.presentedViewController;
    if(!host||host.isBeingDismissed||[host isKindOfClass:UIAlertController.class])return;
    NSArray *tabs=nil;UIView *observed=nil;
    for(UIView *bar in bars.allObjects){
        if(bar.window!=source.window)continue;
        NSArray *found=readTabs(bar);if(!found.count)continue;
        if(!observed||nativeBar(bar)){observed=bar;tabs=found;}
    }
    tabs=tabs?:lastTabs;
    FQGIPanel *page=[[FQGIPanel alloc] initWithStyle:UITableViewStyleInsetGrouped];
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
    page.status=[NSString stringWithFormat:@"%@ · %@\n%@",FGVersion,entry,tabStatus];
    page.tabs=tabs;page.draft=[saved mutableCopy];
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
static UITableViewCell *settingsDidBuildCell(UIViewController *vc,SEL sel,UITableView *table,NSIndexPath *path){
    UITableViewCell *cell=settingsCell(vc,sel,table,path);
    // A custom page can reveal its glass rows only after scrolling. Defer
    // visibleCells until cell creation is finished; never reload or edit a cell.
    if(table.window && pageState(vc).site==FGNoShortcut &&
       (findLabel(cell,@"启用液态玻璃",6) || findLabel(cell,@"液态玻璃参数调节",6)))schedulePageShortcut(vc);
    return cell;
}
static void settingsDidAppear(UIViewController *vc,SEL sel,BOOL animated){
    settingsAppeared(vc,sel,animated);
    schedulePageShortcut(vc);
}
static void settingsWillLayout(UIViewController *vc,SEL sel){
    settingsLayout(vc,sel);
    schedulePageShortcut(vc);
}
static void previewDidLayout(UIView *v,SEL s){previewLayout(v,s);updateEntry(v);}
static void nativeDidLayout(UIView *v,SEL s){nativeLayout(v,s);scheduleBar(v);}
static void nativeDidMove(UIView *v,SEL s){nativeMoved(v,s);scheduleBar(v);}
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
static void changeIndex(UIView *v,SEL s,NSInteger i){legacyIndex(v,s,i);updateHost(v);}
static void changeSelection(UIView *v,SEL s,id item,BOOL force){legacySelect(v,s,item,force);updateHost(v);}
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
    // No dependency on cellItemsArrs, footer callbacks, or preview construction.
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
__attribute__((constructor)) static void boot(void){
    loadOriginalPlugin();
    dispatch_async(dispatch_get_main_queue(),^{
        if(![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.dragon.read"])return;
        bars=[NSHashTable weakObjectsHashTable];previews=[NSHashTable weakObjectsHashTable];entries=[NSHashTable weakObjectsHashTable];
        saved=[NSUserDefaults.standardUserDefaults dictionaryForKey:FGKey]?:@{};revision=1;install();
        NSLog(@"[FQGI] %@ 启动：页面=%d 布局=%d 行=%d 页脚=%d 预览=%d",FGVersion,
              settingsAppeared!=NULL,settingsLayout!=NULL,settingsCell!=NULL,baseHeight && baseFooter,previewLayout!=NULL);
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){
            install();for(UIView *v in bars.allObjects)scheduleBar(v);
        }];
    });
}
