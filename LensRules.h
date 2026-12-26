#pragma once
// Equal-width slots. Keep logical indices independent of the layout direction.
typedef struct { double x, width; } FGLensSlot;
static inline FGLensSlot fgLensSlot(double width, int count, int index, int rtl){
    if(!(width>0) || count<2 || count>10 || index<0 || index>=count)
        return (FGLensSlot){0};
    double unit=width/count;
    return (FGLensSlot){(rtl?count-1-index:index)*unit,unit};
}
static inline int fgLensIndex(double width,int count,double x,int rtl,int current){
    FGLensSlot slot=fgLensSlot(width,count,current,rtl);
    if(!slot.width || x!=x)return current;
    // Hysteresis near a boundary prevents toggling during small finger movements.
    double margin=slot.width*.06;
    if(x>=slot.x-margin && x<=slot.x+slot.width+margin)return current;
    int i=x<=0?0:x>=width?count-1:(int)(x/slot.width);
    if(i>=count)i=count-1;
    return rtl?count-1-i:i;
}
static inline int fgLensHorizontal(double dx,double dy){
    return (dx<0?-dx:dx) > (dy<0?-dy:dy)*1.25;
}
// Logical array order need not match screen order. Zero width means hidden.
static inline int fgMeasuredIndex(const FGLensSlot *slots,int count,double x,int current){
    if(!slots || count<2 || count>10 || x!=x)return current;
    int best=-1;
    double distance=0;
    for(int i=0;i<count;i++){
        FGLensSlot s=slots[i];
        if(!(s.width>0))continue;
        double d=x<s.x?s.x-x:x>s.x+s.width?x-s.x-s.width:0;
        if(i==current && d<=s.width*.06)return current;
        if(best<0 || d<distance){best=i;distance=d;}
    }
    return best<0?current:best;
}
static inline int fgSelection(long live,int count,int cached){
    if(live>=0 && live<count)return (int)live;
    return cached>=0 && cached<count?cached:-1;
}
