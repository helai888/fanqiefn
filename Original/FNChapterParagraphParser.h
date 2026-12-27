#pragma once
#import <UIKit/UIKit.h>
@class NSMutableArray, NSMutableString, NSString, NSError, NSDictionary, NSData;
@interface FNChapterParagraphParser : NSObject
@property(nonatomic, strong) NSMutableArray *paragraphs;
@property(nonatomic, strong) NSMutableString *current;
@property(nonatomic, copy) NSString *chapterTitle;
@property(nonatomic) NSUInteger skippedDepth;
@property(nonatomic) BOOL headingCandidate;
@property(nonatomic, strong) NSError *failure;
- (instancetype)init;
- (void)flush;
- (void)parser:(id)parser didStartElement:(NSString *)element namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qualifiedName attributes:(NSDictionary *)attributes;
- (void)parser:(id)parser didEndElement:(NSString *)element namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qualifiedName;
- (void)parser:(id)parser foundCharacters:(NSString *)string;
- (void)parser:(id)parser foundIgnorableWhitespace:(NSString *)whitespace;
- (void)parser:(id)parser foundCDATA:(NSData *)data;
- (id)parser:(id)parser resolveExternalEntityName:(NSString *)name systemID:(NSString *)systemID;
- (void)parser:(id)parser parseErrorOccurred:(NSError *)error;
@end
