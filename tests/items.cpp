#include "../Original/ItemRules.h"
#include "../Original/ConfigRules.h"
constexpr bool verifyItems(){
    for(int original=0;original<2;original++)for(int master=0;master<2;master++)for(int requested=0;requested<2;requested++){
        if(bool(fnItemHidden(original,master,requested))!=(original || (master && requested)))return false;
        if(fnItemHidden(original,0,requested)!=original)return false;
    }
    return true;
}
constexpr bool verifyGlass(){
    for(int enabled=0;enabled<2;enabled++)for(int material=0;material<=100;material++){
        FNValues saved={enabled,material,100-material};
        FNValues on=fnEffectiveGlass(saved,1),off=fnEffectiveGlass(saved,0);
        if(on.enabled!=enabled || off.enabled!=0 || on.material!=material || off.material!=material ||
           on.selection!=100-material || off.selection!=100-material || saved.enabled!=enabled)return false;
    }
    return true;
}
static_assert(verifyItems(),"all item hidden states and master restoration");
static_assert(verifyGlass(),"master gates glass without discarding saved strengths");
