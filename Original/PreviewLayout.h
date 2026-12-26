#pragma once
#include "CardLayout.h"
enum { FNPreviewHeight=130 };
typedef struct { FNCardFrame covers,plate; } FNPreviewLayout;
static inline int fnPreviewLayout(double w,double h,FNPreviewLayout *out){
    if(!(w>24))return 0;
    out->covers=(FNCardFrame){8,6,w-16,h>12?h-12:0};
    out->plate=(FNCardFrame){10,h>66?h-58:8,w-20,50};
    return 1;
}
static inline double fnPreviewScale(int index,int selection,int modern,double percent){
    return index==1 && selection && !modern?1+.15*percent/100:1;
}
