// Compile-only declarations, excluded from production builds.
#define YES ((_Bool)1)
#define NO ((_Bool)0)
#define CGFLOAT_MAX __DBL_MAX__
typedef _Bool BOOL;
typedef double CGFloat;
typedef struct CGSize { double width,height; } CGSize;
typedef struct CGPoint { double x,y; } CGPoint;
typedef struct CGRect { CGPoint origin; CGSize size; } CGRect;
extern const CGRect CGRectZero;
CGSize CGSizeMake(double,double);
CGRect CGRectMake(double,double,double,double);
@protocol NSObject
@end
@interface NSObject <NSObject>
+ (Class)class;
- (BOOL)isKindOfClass:(Class)c;
- (BOOL)conformsToProtocol:(Protocol *)p;
@end
@interface NSArray<T>:NSObject
- (unsigned long)countByEnumeratingWithState:(void *)state objects:(id __unsafe_unretained *)items count:(unsigned long)n;
@end
@interface UIColor:NSObject
+ (UIColor *)secondarySystemGroupedBackgroundColor;
@end
@interface CALayer:NSObject
@property CGFloat cornerRadius;
@end
@interface UIView:NSObject
@property(strong) UIColor *backgroundColor;
@property(readonly) CALayer *layer;
@property BOOL clipsToBounds;
@property(readonly) NSArray<UIView *> *subviews;
@property CGRect frame,bounds;
- (instancetype)initWithFrame:(CGRect)rect;
- (void)addSubview:(UIView *)view;
- (CGSize)sizeThatFits:(CGSize)size;
- (void)layoutSubviews;
@end
@interface UISlider:UIView @end
@interface UISegmentedControl:UIView @end
#define nil ((id)0)
typedef unsigned long NSUInteger;
typedef struct {double a,b,c,d,tx,ty;} CGAffineTransform;
CGAffineTransform CGAffineTransformMakeScale(double,double);
enum {UIStackViewDistributionFillEqually=1,NSTextAlignmentCenter=1,UIBlurEffectStyleSystemMaterial=8};
@interface NSObject (Construction)
+ (instancetype)alloc;
@end
@interface NSArray (Indexed)
+ (instancetype)arrayWithObjects:(const id[])objects count:(NSUInteger)count;
@property(readonly) NSUInteger count;
- (id)objectAtIndexedSubscript:(NSUInteger)index;
@end
@class NSString;
@interface UIView (Preview)
@property BOOL isAccessibilityElement,userInteractionEnabled;
@property(copy) NSString *accessibilityLabel;
@property CGAffineTransform transform;
@end
@interface UIColor (Preview)
+ (UIColor *)secondarySystemBackgroundColor;
+ (UIColor *)systemIndigoColor;
+ (UIColor *)systemTealColor;
+ (UIColor *)systemOrangeColor;
+ (UIColor *)systemBlueColor;
+ (UIColor *)whiteColor;
+ (UIColor *)labelColor;
@end
@interface UIFont:NSObject
+ (UIFont *)boldSystemFontOfSize:(CGFloat)size;
+ (UIFont *)systemFontOfSize:(CGFloat)size;
@end
@interface UILabel:UIView
@property(copy) NSString *text;
@property(strong) UIFont *font;
@property(strong) UIColor *textColor;
@property long numberOfLines,textAlignment;
@end
@interface UIStackView:UIView
@property long distribution;
@property CGFloat spacing;
@property(readonly) NSArray *arrangedSubviews;
- (void)addArrangedSubview:(UIView *)view;
@end
@interface UIBlurEffect:NSObject
+ (instancetype)effectWithStyle:(long)style;
@end
@interface UIVisualEffectView:UIView
- (instancetype)initWithEffect:(id)effect;
@property(strong) id effect;
@property(readonly) UIView *contentView;
@end
@protocol CALayerDelegate <NSObject> @end
@protocol CAAction @end
@interface NSNull:NSObject
+ (instancetype)null;
@end
@interface NSObject (Factory)
+ (instancetype)new;
@end
typedef const void *CGPathRef;
typedef const void *CGColorRef;
extern NSString *const kCACornerCurveContinuous;
enum { UIViewAutoresizingFlexibleWidth=2,UIViewAutoresizingFlexibleHeight=16,UIUserInterfaceStyleDark=2 };
@interface UIColor (Legacy)
+ (UIColor *)clearColor;
+ (UIColor *)blackColor;
@property(readonly) CGColorRef CGColor;
@end
@interface CALayer (Legacy)
+ (instancetype)layer;
@property BOOL masksToBounds;
@property(copy) NSString *cornerCurve;
@property CGColorRef shadowColor;
@property CGFloat shadowRadius;
@property float shadowOpacity;
@property CGSize shadowOffset;
@property CGPathRef shadowPath;
@property CGRect frame,bounds;
@property(weak) id<CALayerDelegate> delegate;
@property(strong) CALayer *mask;
- (void)insertSublayer:(CALayer *)layer atIndex:(unsigned)index;
@end
@interface CAShapeLayer:CALayer
@property CGColorRef fillColor;
@property CGPathRef path;
@end
@interface UITraitCollection:NSObject
@property(readonly) long userInterfaceStyle;
@end
@interface UIView (Legacy)
@property NSUInteger autoresizingMask;
@property BOOL accessibilityElementsHidden;
@property(readonly) UITraitCollection *traitCollection;
- (void)traitCollectionDidChange:(UITraitCollection *)previous;
- (void)setNeedsLayout;
@end
@interface UIImageView:UIView @end
@interface UIBezierPath:NSObject
+ (instancetype)bezierPathWithRoundedRect:(CGRect)rect cornerRadius:(CGFloat)radius;
@property(readonly) CGPathRef CGPath;
@end
@interface CATransaction:NSObject
+ (void)begin;
+ (void)setDisableActions:(BOOL)value;
+ (void)commit;
@end
typedef long NSInteger;
typedef NSUInteger UIControlState;
enum {UIControlStateNormal=0,UIControlStateSelected=4};
@class UIWindow;
extern NSString *const UIFontTextStyleCaption2,*const NSFontAttributeName;
@interface UIFont (Native)
+ (instancetype)preferredFontForTextStyle:(NSString *)name compatibleWithTraitCollection:(UITraitCollection *)traits;
- (BOOL)isEqual:(id)value;
@end
@interface UIView (Native)
@property(readonly) UIWindow *window;
@property(readonly) UIView *superview;
@property BOOL hidden;
- (void)didMoveToWindow;
- (void)removeFromSuperview;
@end
@interface CALayer (Opacity)
@property float opacity;
@end
@interface NSNumber:NSObject
+ (instancetype)numberWithFloat:(float)value;
+ (instancetype)numberWithBool:(BOOL)value;
- (float)floatValue;
- (BOOL)boolValue;
- (NSInteger)integerValue;
@end
@interface NSArray (Native)
- (NSUInteger)indexOfObjectIdenticalTo:(id)value;
@end
@interface NSEnumerator:NSObject
@property(readonly) NSArray *allObjects;
@end
@interface NSMapTable:NSObject
+ (instancetype)weakToStrongObjectsMapTable;
@property(readonly) NSEnumerator *keyEnumerator;
- (id)objectForKey:(id)key;
- (void)setObject:(id)value forKey:(id)key;
@end
@interface NSDictionary:NSObject
- (id)objectForKeyedSubscript:(id)key;
- (id)mutableCopy;
@end
@interface NSMutableDictionary:NSDictionary
+ (instancetype)dictionary;
- (void)setObject:(id)value forKeyedSubscript:(id)key;
@end
@interface UITabBarItem:NSObject
- (NSDictionary *)titleTextAttributesForState:(UIControlState)state;
- (void)setTitleTextAttributes:(NSDictionary *)attributes forState:(UIControlState)state;
@end
@protocol UITabBarDelegate <NSObject> @end
@interface UITabBar:UIView
@property(copy) NSArray<UITabBarItem *> *items;
@property(strong) UITabBarItem *selectedItem;
@property(weak) id<UITabBarDelegate> delegate;
@end
void *dispatch_get_main_queue(void);
void dispatch_async(void *,void (^)(void));
@interface NSObject (Lens)
- (instancetype)init;
@end
@interface NSArray (Lens)
- (BOOL)isEqualToArray:(NSArray *)other;
@end
@interface NSMutableArray:NSArray
+ (instancetype)array;
- (void)addObject:(id)object;
@end
@interface UIView (Lens)
- (BOOL)isDescendantOfView:(UIView *)view;
- (CGRect)convertRect:(CGRect)rect toView:(UIView *)view;
@end
@interface UIColor (Lens)
- (UIColor *)colorWithAlphaComponent:(CGFloat)alpha;
@end
@interface UIBezierPath (Lens)
+ (instancetype)bezierPathWithRect:(CGRect)rect;
- (void)appendPath:(UIBezierPath *)path;
@end
extern NSString *const kCAFillRuleEvenOdd,*const NSRunLoopCommonModes,*const UIApplicationWillResignActiveNotification;
@interface CAShapeLayer (Lens)
@property(copy) NSString *fillRule;
@end
@interface NSNotificationCenter:NSObject
+ (instancetype)defaultCenter;
- (void)addObserver:(id)observer selector:(SEL)action name:(NSString *)name object:(id)object;
- (void)removeObserver:(id)observer;
@end
@interface NSRunLoop:NSObject
+ (instancetype)mainRunLoop;
@end
@interface CADisplayLink:NSObject
+ (instancetype)displayLinkWithTarget:(id)target selector:(SEL)action;
- (void)addToRunLoop:(NSRunLoop *)loop forMode:(NSString *)mode;
- (void)invalidate;
@end
double CACurrentMediaTime(void);
@protocol UIGestureRecognizerDelegate <NSObject> @end
enum {UIGestureRecognizerStateBegan=1,UIGestureRecognizerStateChanged,UIGestureRecognizerStateEnded};
@interface UIGestureRecognizer:NSObject
@property(readonly) NSInteger state;
- (CGPoint)locationInView:(UIView *)view;
@end
@interface UIPanGestureRecognizer:UIGestureRecognizer
- (CGPoint)velocityInView:(UIView *)view;
@end
@interface UITouch:NSObject
@property(readonly) UIView *view;
@end
@interface NSString:NSObject
+ (instancetype)stringWithFormat:(NSString *)format,...;
@property(readonly) const char *UTF8String;
@end
@interface NSObject (HomeHost)
- (BOOL)respondsToSelector:(SEL)selector;
@end
@interface NSNumber (HomeHost)
+ (instancetype)numberWithLong:(long)value;
@end
@interface NSString (HomeHost)
@property(readonly) NSUInteger length;
@end
enum {UIControlEventTouchUpInside=1<<6};
@interface UIControl:UIView
@property BOOL enabled;
@property(readonly) NSUInteger allControlEvents;
- (void)sendActionsForControlEvents:(NSUInteger)events;
@end
@interface UITabBarItem (HomeHost)
- (instancetype)initWithTitle:(NSString *)title image:(id)image tag:(NSInteger)tag;
@end
enum { UIControlEventPrimaryActionTriggered=1<<13 };
@interface UIView (HostLifecycle)
@property CGFloat alpha;
@property(readonly) NSArray *gestureRecognizers;
- (void)addGestureRecognizer:(UIGestureRecognizer *)g;
- (void)removeGestureRecognizer:(UIGestureRecognizer *)g;
@end
@interface UIGestureRecognizer (HostLifecycle)
- (instancetype)initWithTarget:(id)target action:(SEL)action;
@property(weak) id<UIGestureRecognizerDelegate> delegate;
@property(readonly) UIView *view;
@end
@interface UIPanGestureRecognizer (HostLifecycle)
@property NSUInteger minimumNumberOfTouches,maximumNumberOfTouches;
@end
