#pragma once
// Borrow keys for this lookup only. The caller owns the persisted ID.
static inline int fgIconResolve(const char *const *keys,int count,long live,const char *savedID){
    if(!keys || count<1 || count>10)return -1;
    int cached=-1;
    for(int i=0;i<count;i++){
        if(!keys[i] || !keys[i][0])return -1;
        for(int j=0;j<i;j++)if(!__builtin_strcmp(keys[i],keys[j]))return -1;
        if(savedID && !__builtin_strcmp(keys[i],savedID))cached=i;
    }
    return live>=0 && live<count?(int)live:cached;
}
static inline int fgIconOn(long index,long selected){return index>=0 && index==selected;}
#ifdef __OBJC__
static inline NSString *fgTypeKey(long type){return [NSString stringWithFormat:@"t%ld",type];}
static inline NSInteger fgResolveKeys(NSArray<NSString *> *keys,NSInteger live,NSString *savedID){
    if(keys.count>10)return -1;
    const char *values[10]={0};
    for(NSUInteger i=0;i<keys.count;i++)values[i]=[keys[i] UTF8String];
    return fgIconResolve(values,(int)keys.count,live,savedID.UTF8String);
}
#endif
