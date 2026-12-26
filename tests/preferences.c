#include <assert.h>
#include <math.h>
#include "../PreferenceRules.h"
int main(void){
    for(int i=0;i<4;i++)assert(fgPreferenceIndex(i,4,FGBoth)==i);
    assert(fgPreferenceIndex(-1,4,FGBoth)==FGBoth);
    assert(fgPreferenceIndex(4,4,FGBoth)==FGBoth);
    assert(fgPreferenceIndex(0.25,3,1)==1);
    assert(fgPreferenceIndex(NAN,3,1)==1 && fgPreferenceIndex(INFINITY,3,1)==1);
    assert(!fgChoiceLength(0,0) && fgChoiceLength(120,0) && !fgChoiceLength(121,0));
    assert(!fgChoiceLength(0,1) && fgChoiceLength(65536,1) && !fgChoiceLength(65537,1));
    for(int i=0;i<4;i++)assert(fgModeAfterChoice(i)==(i==FGIcon?FGIcon:FGBoth));
    return 0;
}
