#include <assert.h>
#include "../Original/GlassGeometry.h"
#include "../Original/PreviewLayout.h"
int main(void){
    FNPreviewLayout layout;
    assert(fnPreviewLayout(320,130,&layout));
    assert(fnGlassRadius(40,layout.plate.height)==25);
    assert(fnGlassRadius(12,50)==12 && fnGlassRadius(25,51)==25);
    assert(fnGlassRadius(8,0)==0 && fnGlassRadius(-1,50)==0);
    for(int i=1;i<=512;i++)assert(fnGlassRadius(300,i)==i*.5);
    assert(fnGlassOpacity(1)==.24f && fnGlassOpacity(0)==.16f);
    return 0;
}
