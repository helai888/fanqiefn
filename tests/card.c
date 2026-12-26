#include <assert.h>
#include "../Original/CardLayout.h"
int main(void){
    for(int w=24;w<=1024;w++){
        FNCardLayout layout=fnCardBegin(w);
        assert(fnCardHeight(layout)==16);
        FNCardFrame a=fnCardAppend(&layout,FNCardCompact,99);
        assert(a.x==12 && a.width==w-24 && a.height==28 && a.y==10);
        assert(fnCardHeight(layout)==48);
        FNCardFrame b=fnCardAppend(&layout,FNCardMeasured,18.2);
        assert(b.y==42 && b.height==20);
        FNCardFrame c=fnCardAppend(&layout,FNCardMeasured,22.1);
        assert(c.y==66 && c.height==23);
        FNCardFrame d=fnCardAppend(&layout,FNCardTall,0);
        assert(d.y==93 && d.height==48 && fnCardHeight(layout)==151);
    }
    return 0;
}
