#pragma once
// Coalesce waiting requests. During a pass allow one trailing render, not a loop.
enum { FGIdle, FGQueued, FGDrawing, FGDirty, FGTrailing };
static inline int fgRequest(int state){
    return state==FGIdle?FGQueued:state==FGDrawing?FGDirty:state;
}
static inline int fgFreshImport(unsigned long ticket,unsigned long current,int active,int visible){
    return ticket && ticket==current && active && visible;
}
static inline int fgReuseArtwork(unsigned long version,unsigned long current,int sameTab){
    return sameTab && version==current;
}
static inline int fgUsableNative(int attached,int hidden,double alpha,int interactive,double w,double h){
    return attached && !hidden && alpha>.01 && interactive && w>0 && h>0;
}
static inline unsigned long fgControlAction(unsigned long events,unsigned long touch,unsigned long primary){
    return events&touch?touch:events&primary?primary:0;
}
