#pragma once
#include <string.h>

// Numeric IDs are optional model hints. Both entry buttons use actual row titles.
enum { FGGlassHeading = 570024, FGGlassSwitch = 570142, FGGlassAdjust = 570013 };
static inline int fgGlassSection(int heading, int toggle, int adjust) {
    return adjust && (heading || toggle);
}

typedef enum { FGRowOther, FGRowPluginLink, FGRowSwitch, FGRowAdjust, FGRowHeading } FGRowRole;
static inline FGRowRole fgTitleRole(const char *title) {
    if (!title) return FGRowOther;
    if (!strcmp(title, "番茄净化")) return FGRowPluginLink;
    if (!strcmp(title, "启用液态玻璃")) return FGRowSwitch;
    if (!strcmp(title, "液态玻璃参数调节")) return FGRowAdjust;
    if (!strcmp(title, "液态玻璃")) return FGRowHeading;
    return FGRowOther;
}
static inline FGRowRole fgModelRow(long value) {
    switch (value) {
        case FGGlassHeading: return FGRowHeading;
        case FGGlassSwitch: return FGRowSwitch;
        case FGGlassAdjust: return FGRowAdjust;
        default: return FGRowOther;
    }
}
// Section zero is valid. -1 denotes a missing control. A link in an ordinary
// settings cell is not a title, and controls from different sections never pair.
static inline int fgPluginPage(int title, long switchSection, long adjustSection) {
    return title || (switchSection >= 0 && switchSection == adjustSection);
}

// Only a same-section pair may expand a footer. A page title by itself is not
// evidence of which section should change. Never request a reload twice.
static inline int fgConfirmSection(long toggle, long adjust, long previous) {
    return fgPluginPage(0, toggle, adjust) && toggle != previous;
}
static inline int fgNeedsRowButton(FGRowRole role, int visibleFooter) {
    return role == FGRowPluginLink || (role == FGRowAdjust && !visibleFooter);
}
// Leave the original chevron and the left-hand row action intact. The title
// label may occupy an entire cell even when its actual text is quite short.
static inline double fgRowButtonWidth(double width, double labelEnd) {
    double room = width - 56 - labelEnd - 8;
    return room < 44 ? 0 : room < 64 ? room : 64;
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
