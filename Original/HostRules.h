#pragma once
#include "NativeRules.h"
// UIKit's standard tab bar has five directly selectable slots on phones.
static inline int fnHostReady(const long *types,unsigned long count,unsigned long buttons,long selected){
    return types && count>=2 && count<=5 && buttons==count && selected>=0 &&
        (unsigned long)selected<count && fnNativeIndex(types,count,types[selected])==selected;
}
