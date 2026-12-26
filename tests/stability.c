#include <assert.h>
#include "../StabilityRules.h"
int main(void){
    assert(fgRequest(FGIdle)==FGQueued && fgRequest(FGQueued)==FGQueued);
    assert(fgRequest(FGDrawing)==FGDirty && fgRequest(FGDirty)==FGDirty);
    assert(fgRequest(FGTrailing)==FGTrailing);
    assert(fgFreshImport(2,2,1,1) && !fgFreshImport(1,2,1,1));
    assert(!fgFreshImport(2,2,0,1) && !fgFreshImport(2,2,1,0));
    assert(fgReuseArtwork(8,8,1) && !fgReuseArtwork(8,9,1) && !fgReuseArtwork(8,8,0));
    for(int n=0;n<64;n++)assert(fgUsableNative(n&1,!(n&2),n&4,n&8,n&16,n&32)==(n==63));
    assert(fgControlAction(3,1,2)==1 && fgControlAction(2,1,2)==2 && !fgControlAction(4,1,2));
}
