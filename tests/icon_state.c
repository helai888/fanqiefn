#include <assert.h>
#include "../IconState.h"
int main(void){
    const char *keys[]={"t10","t20","t30","t40","t50","t60","t70","t80","t90","t100"};
    for(int n=1;n<=10;n++)for(int offset=0;offset<n;offset++){
        const char *order[10];
        for(int i=0;i<n;i++)order[i]=keys[(i+offset)%n];
        for(int i=0;i<n;i++){
            int sel=fgIconResolve(order,n,-1,keys[i]);
            assert(sel==(i+n-offset)%n);
            for(int j=0;j<n;j++){
                assert(fgIconOn(j,sel)==(order[j]==keys[i]));
                assert(fgIconResolve(order,n,j,keys[i])==j);
            }
        }
    }
    const char *mixed[]={"t0:我的","title.书架","t0:书城"};
    assert(fgIconResolve(mixed,3,99,"t0:书城")==2);
    assert(fgIconResolve(mixed,3,-1,"title.书架")==1);
    assert(fgIconResolve(mixed,3,-1,"t0")==-1);
    assert(fgIconResolve(mixed,3,-1,0)==-1);
    assert(!fgIconOn(-1,-1));
    mixed[2]=mixed[0];assert(fgIconResolve(mixed,3,0,0)==-1);
    assert(fgIconResolve(keys,11,0,0)==-1);
    assert(fgIconResolve(keys,0,0,0)==-1);
}
