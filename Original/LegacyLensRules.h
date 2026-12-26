#pragma once
typedef struct { double x,y,width,height; } FNLensRect;
static inline FNLensRect fnLensRect(double w,double h,long n,long i){
    if(!(w>8 && h>6) || n<=0 || i<0 || i>=n)return (FNLensRect){0};
    double unit=(w-8)/n;
    return (FNLensRect){4+unit*i,3,unit,h-6};
}
static inline int fnLensHorizontal(double vx,double vy){return __builtin_fabs(vx)>__builtin_fabs(vy);}
static inline long fnLensHit(double x,double w,long n){
    if(!(w>8) || n<=0 || x!=x)return -1;
    if(x<=4)return 0;
    if(x>=w-4)return n-1;
    long i=(long)((x-4)/((w-8)/n));
    return i<n?i:n-1;
}
static inline double fnLensDragX(double x,double w,double unit){
    double left=x-unit*.5,right=w-4-unit;
    return left<4?4:left>right?right:left;
}
static inline double fnLensDeadline(double now){return now+.7;}
static inline int fnLensExpired(double now,double deadline){return deadline>0 && now>=deadline;}
static inline int fnLensVisible(int attached,int hidden,double width,double height){
    return attached && !hidden && width>0 && height>0;
}
static inline int fnLensSnapshotValid(int samePlate,int sameButtons,double w,double h,double oldW,double oldH){
    return samePlate && sameButtons && w==oldW && h==oldH;
}

#include "../LensRules.h"
// Keep the host's indices even when screen order is reversed.
typedef struct { FGLensSlot slots[10]; int count; } FNLensLayout;
static inline int fnLensLayoutValid(const FNLensLayout *layout,double width){
    if(layout->count<2 || layout->count>10 || !(width>8) || !__builtin_isfinite(width))return 0;
    for(int i=0;i<layout->count;i++){
        FGLensSlot a=layout->slots[i];
        if(!(a.x>=4 && a.width>0 && a.x+a.width<=width-4))return 0;
        for(int j=0;j<i;j++){
            FGLensSlot b=layout->slots[j];
            if(a.x<b.x+b.width && b.x<a.x+a.width)return 0;
        }
    }
    return 1;
}
static inline int fnLensSameLayout(FNLensLayout a,FNLensLayout b){
    if(a.count!=b.count || a.count<2 || a.count>10)return 0;
    for(int i=0;i<a.count;i++){
        if(a.slots[i].x!=b.slots[i].x || a.slots[i].width!=b.slots[i].width)return 0;
    }
    return 1;
}
static inline FGLensSlot fnLensClip(double x,double width,double plateWidth){
    if(!__builtin_isfinite(x) || !__builtin_isfinite(width) || !(width>0))return (FGLensSlot){0};
    double left=x<4?4:x,right=x+width;
    if(right>plateWidth-4)right=plateWidth-4;
    return right>left?(FGLensSlot){left,right-left}:(FGLensSlot){0};
}
