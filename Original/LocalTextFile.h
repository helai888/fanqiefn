#pragma once
#import <Foundation/Foundation.h>

// Only accepts text explicitly entered by the user. No App data or network access.
enum { FNLocalTextByteLimit=1048576 };
typedef NS_ENUM(NSInteger,FNLocalTextStatus) {
    FNLocalTextOK=0, FNLocalTextEmpty, FNLocalTextTooLarge, FNLocalTextEncoding, FNLocalTextWriteFailed
};
static NSData *fnLocalTextData(NSString *text,FNLocalTextStatus *status){
    if(status)*status=FNLocalTextOK;
    // For valid Unicode, the UTF-8 byte count is at least the UTF-16 code unit count.
    if(text.length>FNLocalTextByteLimit){if(status)*status=FNLocalTextTooLarge;return nil;}
    if(![text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length){
        if(status)*status=FNLocalTextEmpty;
        return nil;
    }
    NSData *data=[text dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO];
    if(!data){if(status)*status=FNLocalTextEncoding;return nil;}
    if(data.length>FNLocalTextByteLimit){if(status)*status=FNLocalTextTooLarge;return nil;}
    return data;
}
static NSURL *fnWriteLocalText(NSString *text,FNLocalTextStatus *status){
    NSData *data=fnLocalTextData(text,status);
    if(!data)return nil;
    NSFileManager *files=NSFileManager.defaultManager;
    NSString *name=[@"fanqiefn-text-" stringByAppendingString:NSUUID.UUID.UUIDString];
    NSURL *dir=[files.temporaryDirectory URLByAppendingPathComponent:name isDirectory:YES];
    if(![files createDirectoryAtURL:dir withIntermediateDirectories:NO attributes:nil error:NULL]){
        if(status)*status=FNLocalTextWriteFailed;
        return nil;
    }
    NSURL *url=[dir URLByAppendingPathComponent:@"本地文本.txt" isDirectory:NO];
    if(![data writeToURL:url options:NSDataWritingAtomic error:NULL]){
        [files removeItemAtURL:dir error:NULL];
        if(status)*status=FNLocalTextWriteFailed;
        return nil;
    }
    return url;
}
