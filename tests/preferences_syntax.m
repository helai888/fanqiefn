// Foundation declarations for syntax checking only, outside the Theos target.
#define FG_PORTABLE 1
#define nil ((id)0)
typedef _Bool BOOL;
@interface NSObject
+ (Class)class;
- (BOOL)isKindOfClass:(Class)c;
- (id)copy;
- (id)mutableCopy;
@end
@interface NSString:NSObject
+ (id)stringWithFormat:(NSString *)format,...;
- (id)stringByAppendingString:(NSString *)s;
- (BOOL)hasSuffix:(NSString *)s;
- (unsigned long)length;
@end
@interface NSNumber:NSObject
+ (id)numberWithInt:(int)i;
- (double)doubleValue;
@end
@interface NSData:NSObject @end
@interface NSDictionary:NSObject
+ (id)dictionaryWithObjects:(const id[])objects forKeys:(const id[])keys count:(unsigned long)n;
- (id)objectForKeyedSubscript:(id)key;
- (unsigned long)countByEnumeratingWithState:(void *)state objects:(id __unsafe_unretained *)items count:(unsigned long)count;
@end
@interface NSMutableDictionary:NSDictionary
- (void)setObject:(id)obj forKeyedSubscript:(id)key;
- (void)removeObjectForKey:(id)key;
@end
@interface NSUserDefaults:NSObject
- (NSDictionary *)dictionaryForKey:(NSString *)key;
- (void)setObject:(id)obj forKey:(NSString *)key;
@end
#import "../IconPreferences.h"
