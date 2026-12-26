"""Compile actual modified fragments against declarations, not a full SDK test."""
from pathlib import Path
import subprocess
root=Path(__file__).resolve().parents[1]
s=(root/'Icons.m').read_text()
def part(start,end):
    a=s.index(start);return s[a:s.index(end,a)]
unit='''
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "StabilityRules.h"
@interface NSNumber (Queue)
+ (instancetype)numberWithInt:(int)i;
- (int)intValue;
@end
@interface NSObject (Compare)
- (BOOL)isEqual:(id)o;
@end
@interface UIImage:NSObject @end
@interface UITabBarItem (Images)
@property(strong) UIImage *image,*selectedImage;
@end
@interface UIView (Reload)
- (void)reloadData;
@end
@interface UINavigationController:NSObject
@property BOOL isBeingDismissed;
@property(strong) id topViewController;
@end
@interface UITableViewController:NSObject
@property(strong) UIView *tableView;
@property(strong) UINavigationController *navigationController;
@property BOOL isMovingFromParentViewController;
- (void)viewDidDisappear:(BOOL)animated;
@end
@interface NSData:NSObject
@property NSUInteger length;
@end
void fgSetIcon(id,id,id);
int fgChoiceLength(NSUInteger,int);
void note(id,id,id);
static char kQueued;
static NSUInteger revision;
static NSMutableArray *bars;
void updateBar(UIView *);
UIImage *itemArtwork(NSDictionary *,BOOL);
'''
unit+=part('@interface FQGIImages','static UIImage *itemArtwork(')
unit+=part('static void restoreItem','@interface FQGISurface')
unit+=part('static void scheduleBar(UIView *bar){','// Direct path')
unit+='@interface FQGIChooser:UITableViewController\n'+part('@property(nonatomic,strong) NSMutableDictionary *draft;\n@property(nonatomic,copy) NSDictionary *tab;', '- (void)viewDidLoad')
unit+=part('- (void)viewDidDisappear:(BOOL)animated {','- (void)picker:(PHPickerViewController *)picker')+'@end\n'
subprocess.run(['clang','-target','arm64-apple-ios15.0','-fobjc-arc','-fblocks','-Werror','-I',root/'tests/stubs','-I',root,'-x','objective-c','-fsyntax-only','-'],input=unit,text=True,check=True)
print('Icons.m: image cache, import completion and scheduling syntax OK')
