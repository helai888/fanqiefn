#include "../Original/ConfigRules.h"
constexpr bool verify(){
    for(unsigned mask=1;mask<=7;mask++)for(int replace=0;replace<2;replace++){
        FNValues v={1,52,74};
        if(!fnApply(&v,{0,0,98},mask,replace))return false;
        if(v.enabled!=((mask&1)?0:!replace) || v.material!=((mask&2)?0:replace?100:52) ||
           v.selection!=((mask&4)?98:replace?100:74))return false;
    }
    FNValues v={0,0,0};
    if(!fnApply(&v,{1,25,100},FNFull,1))return false;
    FNValues copy=fnDefaults();
    if(!fnApply(&copy,v,FNFull,0)||copy.enabled!=1||copy.material!=25||copy.selection!=100)return false;
    return !fnApply(&v,{0,101,40},7,1) && !fnApply(&v,{0,0,-1},7,0) &&
        !fnApply(&v,{2,1,1},7,1) && !fnApply(&v,{},0,1) && !fnApply(&v,{},8,1) &&
        v.enabled==1 && v.material==25 && v.selection==100;
}
static_assert(verify(),"merge, replace, reject and round trip");
static_assert(fnPercent(0),"zero");
static_assert(fnPercent(100),"max");
static_assert(!fnPercent(1.5),"fraction");
static_assert(!fnPercent(-1),"negative");
static_assert(!fnPercent(101),"overflow");
static_assert(fnGlassModeValid(FNGlassTextAndIcon),"accept text and icon");
static_assert(fnGlassModeValid(FNGlassIconOnly),"accept icon only");
static_assert(fnGlassModeValid(FNGlassTextOnly),"accept text only");
static_assert(!fnGlassModeValid(-1),"reject negative mode");
static_assert(!fnGlassModeValid(3),"reject out-of-range mode");
static_assert(!fnGlassModeValid(1.5),"reject fractional mode");
static_assert(fnGlassShowsIcon(FNGlassTextAndIcon),"show icon in combined mode");
static_assert(fnGlassShowsText(FNGlassTextAndIcon),"show text in combined mode");
static_assert(fnGlassShowsIcon(FNGlassIconOnly),"show icon in icon-only mode");
static_assert(!fnGlassShowsText(FNGlassIconOnly),"hide text in icon-only mode");
static_assert(!fnGlassShowsIcon(FNGlassTextOnly),"hide icon in text-only mode");
static_assert(fnGlassShowsText(FNGlassTextOnly),"show text in text-only mode");
