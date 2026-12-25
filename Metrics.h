#pragma once
// Points, independent of device scale. The preview and both live bars use these metrics.
typedef enum { FGOriginal = 0, FGText = 1, FGBoth = 2, FGIcon = 3 } FGMode;
typedef struct { double icon, gap, font, top; } FGBox;
static inline double fgMin(double x, double y){return x < y ? x : y;}
static inline double fgMax(double x, double y){return x > y ? x : y;}
static inline int fgOption(long value, int limit, int fallback){return value>=0 && value<limit?(int)value:fallback;}
static inline FGBox fgBox(double w,double h,int mode,int size,double titleSize){
    FGBox b={0,0,0,0};
    if(w<16 || h<20 || mode==FGOriginal)return b;
    int scale=fgOption(size,3,1);
    if(mode==FGText)b.font=fgMin(h*0.58, titleSize>0?titleSize:14);
    if(mode==FGBoth){b.font=fgMin(titleSize>0?titleSize:11,fgMin(h*0.29,12.5));b.gap=h>39?2:1;}
    if(mode==FGIcon || mode==FGBoth){
        double ideal=(mode==FGIcon?26:21)+(scale-1)*3;
        b.icon=fgMax(0,fgMin(ideal,fgMin(w-8,h-4-b.font*1.25-b.gap)));
    }
    b.top=(h-b.icon-b.gap-b.font*1.25)*0.5;
    return b;
}
