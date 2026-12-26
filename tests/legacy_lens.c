#include <assert.h>
#include "../Original/LegacyLensRules.h"
int main(void){
    for(int n=1;n<=10;n++)for(int w=120;w<=1024;w++)for(int i=0;i<n;i++){
        FNLensRect r=fnLensRect(w,50,n,i);
        assert(r.y==3 && r.height==44 && r.x>=4 && r.x+r.width<=w-3.99999);
        assert(fnLensHit(r.x+r.width*.5,w,n)==i);
        assert(fnLensDragX(-100,w,r.width)==4);
        assert(fnLensDragX(2000,w,r.width)==w-4-r.width);
    }
    assert(!fnLensRect(8,50,4,0).width && !fnLensRect(320,6,4,0).width);
    assert(!fnLensRect(320,50,4,4).width && fnLensHit(7,320,0)==-1);
    assert(fnLensHit(-20,320,4)==0 && fnLensHit(330,320,4)==3);
    assert(fnLensHorizontal(-11,10) && !fnLensHorizontal(10,-10) && !fnLensHorizontal(0,20));
    assert(fnLensVisible(1,0,40,50) && !fnLensVisible(1,1,40,50) && !fnLensVisible(0,0,40,50));
    double end=fnLensDeadline(1);
    assert(!fnLensExpired(99,0) && !fnLensExpired(1.69,end) && fnLensExpired(1.7,end));
    assert(fnLensSnapshotValid(1,1,320,50,320,50));
    assert(!fnLensSnapshotValid(1,0,320,50,320,50));
    assert(!fnLensSnapshotValid(0,1,320,50,320,50));
    assert(!fnLensSnapshotValid(1,1,640,50,320,50));
    assert(!fnLensSnapshotValid(1,1,320,44,320,50));
    FNLensLayout a={.count=3,.slots={fnLensClip(210,110,320),fnLensClip(60,140,320),fnLensClip(0,60,320)}};
    assert(fnLensLayoutValid(&a,320));
    assert(a.slots[2].x==4 && a.slots[2].width==56 && a.slots[0].width==106);
    for(int x=-10;x<=330;x++){
        int expected=x<60?2:x<205?1:0; // Equal distances favor the first host index.
        assert(fgMeasuredIndex(a.slots,3,x,-1)==expected);
    }
    assert(fnLensSameLayout(a,a));
    FNLensLayout b=a;b.slots[1].width++;
    assert(fnLensLayoutValid(&b,320) && !fnLensSameLayout(a,b));
    b.slots[1].width=151;
    assert(!fnLensLayoutValid(&b,320));
    b.slots[1]=fnLensClip(330,20,320);
    assert(!fnLensLayoutValid(&b,320));
    b.count=11;assert(!fnLensLayoutValid(&b,320));
    assert(!fnLensClip(__builtin_nan(""),100,320).width);
    return 0;
}
