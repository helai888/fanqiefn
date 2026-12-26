#include "../NavigationRules.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    // The first screenshot is a link, not the plugin page. The second needs
    // a separate action if the section footer cannot actually be seen.
    assert(fgTitleRole("番茄净化")==FGRowPluginLink);
    assert(fgTitleRole("液态玻璃")==FGRowHeading);
    assert(fgTitleRole("启用液态玻璃")==FGRowSwitch);
    assert(fgTitleRole("液态玻璃参数调节")==FGRowAdjust);
    assert(fgTitleRole("清理缓存")==FGRowOther);
    assert(fgTitleRole("配置备份")==FGRowOther);
    assert(fgTitleRole("导航图标设置")==FGRowOther);
    assert(fgTitleRole("番茄净化说明")==FGRowOther);
    assert(fgTitleRole(NULL)==FGRowOther);
    for (int footer=0; footer<2; ++footer) {
        assert(fgNeedsRowButton(FGRowPluginLink,footer));
        assert(fgNeedsRowButton(FGRowAdjust,footer)==!footer);
        assert(!fgNeedsRowButton(FGRowSwitch,footer));
        assert(!fgNeedsRowButton(FGRowOther,footer));
        assert(!fgNeedsRowButton(FGRowHeading,footer));
    }
    assert(fgModelRow(570013)==FGRowAdjust);
    assert(fgModelRow(570142)==FGRowSwitch);
    assert(fgModelRow(570024)==FGRowHeading);
    assert(fgModelRow(570025)==FGRowOther);
    assert(fgConfirmSection(4,4,-1));
    assert(fgConfirmSection(0,0,-1));
    assert(!fgConfirmSection(4,4,4));
    assert(!fgConfirmSection(4,5,-1));
    assert(!fgConfirmSection(-1,-1,4));
    assert(fgRowButtonWidth(402,94)==64);
    assert(fgRowButtonWidth(402,153)==64);
    assert(fgRowButtonWidth(320,210)==46);
    assert(fgRowButtonWidth(320,240)==0);
    for(int w=280;w<=768;w++) for(int x=30;x<=w;x++) {
        double b=fgRowButtonWidth(w,x);
        assert(!b || (b>=44 && b<=64 && x+8+b+56<=w));
    }
    puts("entry: links, model, footer, reuse and widths OK");
}
