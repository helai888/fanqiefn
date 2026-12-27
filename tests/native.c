#include <assert.h>
#include "../Original/NativeRules.h"
int main(void){
    int queued=0;
    for(int i=0;i<100;i++)queued+=fnCanQueue(1,queued);
    assert(queued==1 && !fnCanQueue(0,0));
    assert(!fnCanApply(0,1) && !fnCanApply(1,0) && fnCanApply(1,1));
    long types[]={20,10,30};
    assert(fnNativeIndex(types,3,10)==1 && fnNativeIndex(types,3,30)==2);
    assert(fnNativeIndex(types,3,99)==-1 && fnNativeIndex(types,0,10)==-1);
    types[1]=20;assert(fnNativeIndex(types,3,30)==-1);
    return 0;
}
