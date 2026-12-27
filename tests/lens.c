#include <assert.h>
#include "../LensRules.h"
int main(void){
    for(int n=2;n<=10;n++)for(int rtl=0;rtl<2;rtl++)for(int i=0;i<n;i++){
        FGLensSlot s=fgLensSlot(375.5,n,i,rtl);
        assert(s.x>=0 && s.x+s.width<=375.5001);
        for(int start=0;start<n;start++)
            assert(fgLensIndex(375.5,n,s.x+s.width/2,rtl,start)==i);
        assert(fgLensIndex(375.5,n,-500,rtl,i)==(rtl?n-1:0));
        assert(fgLensIndex(375.5,n,500,rtl,i)==(rtl?0:n-1));
    }
    assert(fgLensIndex(400,4,105,0,0)==0);
    assert(fgLensIndex(400,4,107,0,0)==1);
    assert(fgLensIndex(400,4,95,0,1)==1);
    assert(fgLensIndex(400,4,93,0,1)==0);
    assert(fgLensIndex(0,4,100,0,2)==2);
    assert(!fgLensSlot(200,0,0,0).width && !fgLensSlot(200,4,4,0).width);
    assert(!fgLensHorizontal(1,2) && !fgLensHorizontal(0,0) && fgLensHorizontal(-10,2));
    FGLensSlot slots[]={{140,60},{0,40},{40,0},{50,90}};
    assert(fgMeasuredIndex(slots,4,10,0)==1);
    assert(fgMeasuredIndex(slots,4,46,0)==3);
    assert(fgMeasuredIndex(slots,4,141,3)==3);
    assert(fgMeasuredIndex(slots,4,146,3)==0);
    assert(fgMeasuredIndex(slots,4,-90,3)==1);
    assert(fgMeasuredIndex(slots,4,210,3)==0);
    assert(fgSelection(3,4,1)==3);
    assert(fgSelection(-1,4,2)==2);
    assert(fgSelection(4,4,5)==-1);
    assert(fgSelection(0x7fffffff,4,0)==0);
    return 0;
}
