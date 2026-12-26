#pragma once
static inline double fnGlassRadius(double requested,double height){
    if(!(requested>0 && height>0))return 0;
    return requested<height*.5?requested:height*.5;
}
static inline float fnGlassOpacity(int dark){return dark?.24f:.16f;}
