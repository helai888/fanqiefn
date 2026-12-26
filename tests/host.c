#include <assert.h>
#include "../Original/HostRules.h"
int main(void){
    long ids[]={9,0,2,7,4,5};
    for(unsigned long n=0;n<=6;n++)for(long i=-1;i<=6;i++)
        assert(fnHostReady(ids,n,n,i)==(n>=2 && n<=5 && i>=0 && (unsigned long)i<n));
    assert(!fnHostReady(ids,4,3,0));
    assert(!fnHostReady(0,4,4,0));
    ids[3]=ids[0];assert(!fnHostReady(ids,4,4,1));
    ids[3]=11;assert(fnHostReady(ids,4,4,1));
    assert(fnNativeIndex(ids,4,11)==3);
}
