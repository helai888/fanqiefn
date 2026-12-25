#pragma once
// Numeric IDs are only hints for the original section footer. The independent
// settings shortcut uses the title or the two visible glass rows instead.
enum { FGGlassHeading = 570024, FGGlassSwitch = 570142, FGGlassAdjust = 570013 };
static inline int fgGlassSection(int heading, int toggle, int adjust) {
    return adjust && (heading || toggle);
}

// Section zero is valid. -1 denotes a missing control. A link in an ordinary
// settings cell is not a title, and controls from different sections never pair.
static inline int fgPluginPage(int title, long switchSection, long adjustSection) {
    return title || (switchSection >= 0 && switchSection == adjustSection);
}

typedef enum { FGNoShortcut, FGNavigationItem, FGTitleButton, FGTableHeader } FGShortcutSite;
static inline FGShortcutSite fgShortcutSite(int pluginPage, int standardBar,
                                            int clearTitleSpace, int freeHeader) {
    if (!pluginPage) return FGNoShortcut;
    if (standardBar) return FGNavigationItem;
    if (clearTitleSpace) return FGTitleButton;
    return freeHeader ? FGTableHeader : FGNoShortcut;
}
// A compact native item can put a label in a container shorter than 30 pt.
// Anchor to the label's actual position instead of silently dropping the icon.
typedef struct { double x,y,w,h; } FGSlot;
static inline FGSlot fgLabelSlot(double width, double height, double unit,
                                double centerX, double centerY) {
    if (!(width>=120 && height>=22 && unit>=18 && centerX>0 && centerX<width &&
          centerY>0 && centerY<height)) return (FGSlot){0};
    double h = height<52 ? height:52;
    double x = centerX-unit/2, y = centerY-h/2;
    if (x<0) x=0;
    if (x+unit>width) x=width-unit;
    if (y<0) y=0;
    if (y+h>height) y=height-h;
    return (FGSlot){x,y,unit,h};
}
