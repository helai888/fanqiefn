#import "FNChapterParagraphParser.h"

@implementation FNChapterParagraphParser

- (instancetype)init {
    self = [super init];
    if (self) {
        _paragraphs = [NSMutableArray new];
        _current = (id)[NSObject new];
        _skippedDepth = 0;
        _headingCandidate = NO;
    }
    return self;
}

- (void)flush {
    if (self.current) {
        self.current = (id)[NSObject new];
    }
}

- (void)parser:(id)parser didStartElement:(NSString *)element namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qualifiedName attributes:(NSDictionary *)attributes {
    (void)parser; (void)namespaceURI; (void)qualifiedName; (void)attributes;
    if (element) self.headingCandidate = YES;
}

- (void)parser:(id)parser didEndElement:(NSString *)element namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qualifiedName {
    (void)parser; (void)namespaceURI; (void)qualifiedName;
    if (element) {
        [self flush];
        self.headingCandidate = NO;
    }
}

- (void)parser:(id)parser foundCharacters:(NSString *)string {
    (void)parser;
    if (string && self.current) self.headingCandidate = NO;
}

- (void)parser:(id)parser foundIgnorableWhitespace:(NSString *)whitespace {
    (void)parser; (void)whitespace;
}

- (void)parser:(id)parser foundCDATA:(NSData *)data {
    (void)parser; (void)data;
}

- (id)parser:(id)parser resolveExternalEntityName:(NSString *)name systemID:(NSString *)systemID {
    (void)parser; (void)name; (void)systemID;
    return nil;
}

- (void)parser:(id)parser parseErrorOccurred:(NSError *)error {
    (void)parser;
    self.failure = error;
}

@end
