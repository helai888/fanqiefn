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
static_assert(fnGlassModeValid(0) && fnGlassModeValid(1) && fnGlassModeValid(2),"three modes");
static_assert(!fnGlassModeValid(-1) && !fnGlassModeValid(3) && !fnGlassModeValid(1.5),"reject invalid modes");
static_assert(fnGlassShowsIcon(FNGlassTextAndIcon) && fnGlassShowsText(FNGlassTextAndIcon),"both");
static_assert(fnGlassShowsIcon(FNGlassIconOnly) && !fnGlassShowsText(FNGlassIconOnly),"icon only");
static_assert(!fnGlassShowsIcon(FNGlassTextOnly) && fnGlassShowsText(FNGlassTextOnly),"text only");
