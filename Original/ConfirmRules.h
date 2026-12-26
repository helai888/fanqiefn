#pragma once
// Bounded settling window, not timing constants from the original module.
static inline int fnConfirmDelay(int attempt){
    const int ms[]={40,150,450};
    return attempt>=0 && attempt<3?ms[attempt]:0;
}
static inline int fnConfirmCurrent(int attached,int sameWindow,int sameRequest,int hidden){
    return attached && sameWindow && sameRequest && !hidden;
}
static inline int fnNeedsSync(long resolved,long actual,long displayed,int matchingItem){
    return resolved>=0 && (actual!=displayed || !matchingItem);
}
