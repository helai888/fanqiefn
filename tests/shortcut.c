#include "../NavigationRules.h"
#include <stdio.h>

// A title match must work even if no numeric footer is available. Blank or
// unrelated screens must not acquire an entry just because space is available.
int main(void) {
    static const struct {
        int title;
        long toggle, adjust;
        int match;
    } pages[] = {
        {1,-1,-1,1}, {1,2,-1,1}, {1,-1,3,1}, {1,2,3,1},
        {0,-1,-1,0}, {0,0,-1,0}, {0,-1,0,0}, {0,2,3,0},
        {0,0,0,1}, {0,5,5,1}, {0,27,27,1}, {0,-2,-2,0}
    };
    // Bits: 4=standard bar, 2=clear space by custom title, 1=free table header.
    static const FGShortcutSite expected[8] = {
        FGNoShortcut, FGTableHeader, FGTitleButton, FGTitleButton,
        FGNavigationItem, FGNavigationItem, FGNavigationItem, FGNavigationItem
    };
    unsigned checks=0;
    for (unsigned i=0;i<sizeof pages/sizeof pages[0];i++) {
        int match=fgPluginPage(pages[i].title,pages[i].toggle,pages[i].adjust);
        if (match!=pages[i].match) {fprintf(stderr,"page %u failed\n",i); return 1;}
        for (unsigned mask=0;mask<8;mask++) {
            FGShortcutSite site=fgShortcutSite(match,mask&4,mask&2,mask&1);
            if (site!=(pages[i].match?expected[mask]:FGNoShortcut)) {
                fprintf(stderr,"page %u position %u failed\n",i,mask); return 2;
            }
            checks++;
        }
    }
    printf("shortcut routes: %u passed\n",checks);
    return 0;
}
