#pragma once
// UIKit inputs use points. Measuring and applying use the same cursor.
typedef struct { double width, nextY; } FNCardLayout;
typedef struct { double x,y,width,height; } FNCardFrame;
typedef enum { FNCardMeasured, FNCardCompact, FNCardTall } FNCardRow;
static inline FNCardLayout fnCardBegin(double width){
    return (FNCardLayout){width-24,10};
}
static inline FNCardFrame fnCardAppend(FNCardLayout *layout,FNCardRow row,double measured){
    double h=row==FNCardTall?48:row==FNCardCompact?28:__builtin_ceil(measured);
    if(h<20)h=20;
    FNCardFrame result={12,layout->nextY,layout->width,h};
    layout->nextY+=h+4;
    return result;
}
static inline double fnCardHeight(FNCardLayout layout){return layout.nextY+6;}
