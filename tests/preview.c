#include <assert.h>
#include "../Original/PreviewLayout.h"
int main(void){
    FNPreviewLayout layout={0};
    assert(!fnPreviewLayout(24,130,&layout));
    for(int width=49;width<=1024;width++){
        FNCardLayout card=fnCardBegin(width);
        FNCardFrame row=fnCardAppend(&card,FNCardMeasured,FNPreviewHeight);
        assert(fnCardHeight(card)==150);
        assert(fnPreviewLayout(row.width,row.height,&layout));
        assert(layout.covers.x==8 && layout.covers.y==6 && layout.covers.width==width-40 && layout.covers.height==118);
        assert(layout.plate.x==10 && layout.plate.y==72 && layout.plate.width==width-44 && layout.plate.height==50);
    }
    assert(fnPreviewLayout(300,10,&layout) && layout.covers.height==0 && layout.plate.y==8);
    assert(fnPreviewScale(1,1,0,100)==1.15 && fnPreviewScale(1,1,0,0)==1);
    assert(fnPreviewScale(0,1,0,100)==1 && fnPreviewScale(1,0,0,100)==1 && fnPreviewScale(1,1,1,100)==1);
    return 0;
}
