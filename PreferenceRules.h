#pragma once
#include "Metrics.h"
enum { FGMaxSymbolLength=120, FGMaxImageBytes=65536 };
static inline int fgPreferenceIndex(double number,int count,int fallback){
    if(!(number>=0 && number<count))return fallback;
    int i=(int)number;
    return number==i?i:fallback;
}
static inline int fgChoiceLength(unsigned long length,int isImage){
    return length>0 && length<=(unsigned long)(isImage?FGMaxImageBytes:FGMaxSymbolLength);
}
static inline int fgModeAfterChoice(int mode){return mode< FGBoth?FGBoth:mode;}
