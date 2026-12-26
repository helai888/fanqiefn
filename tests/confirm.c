#include <assert.h>
#include "../Original/ConfirmRules.h"
int main(void){
    for(int mask=0;mask<16;mask++)
        assert(fnConfirmCurrent(mask&1,mask&2,mask&4,mask&8)==(mask==7));
    assert(!fnNeedsSync(0,11,11,1)); // host declined and original item restored
    assert(fnNeedsSync(1,22,11,0)); // delayed acceptance
    assert(fnNeedsSync(2,11,11,0)); // same type, item replaced on reorder
    assert(!fnNeedsSync(-1,22,11,0)); // unmapped host selection
    int last=0,i=0;
    for(;fnConfirmDelay(i);i++){
        assert(i<3 && fnConfirmDelay(i)>last && fnConfirmDelay(i)<500);
        last=fnConfirmDelay(i);
    }
    assert(i==3 && !fnConfirmDelay(-1));
}
