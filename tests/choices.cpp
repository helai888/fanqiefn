#include "../Original/NavigationChoices.h"
constexpr bool verifyChoices(){
    for(int t=0;t<32;t++)for(int b=0;b<32;b++)for(int l=0;l<=5;l++){
        bool visible=!l || (b/(1<<(l-1)))%2==0;
        if(bool(fnValidChoices(t,b,l))!=(visible && t!=31 && b!=31))return false;
    }
    return true;
}
static_assert(verifyChoices(),"all 6144 navigation combinations");
static_assert(!fnValidChoices(-1,0,0),"negative");
static_assert(!fnValidChoices(0,32,0),"outside mask");
static_assert(!fnValidChoices(0,0,6),"outside tabs");
static_assert(!fnChoiceNumber(1.5,30),"fractional");

constexpr bool verifyEffective(){
    for(int t=0;t<31;t++)for(int b=0;b<31;b++)for(int l=0;l<=5;l++){
        if(!fnValidChoices(t,b,l))continue;
        FNNavigationSettings saved={t,b,l};
        if(!fnSameNavigation(fnEffectiveNavigation(saved,1),saved))return false;
        if(!fnSameNavigation(fnEffectiveNavigation(saved,0),{0,0,0}))return false;
    }
    return !fnSameNavigation({1,0,0},{0,0,0}) && !fnSameNavigation({0,1,0},{0,0,0}) &&
        !fnSameNavigation({0,0,1},{0,0,0});
}
static_assert(verifyEffective(),"master switch neutralizes settings without changing saved values");

#include "../Original/BottomTabRules.h"
constexpr int reordered[]={4,1,-1,0};
constexpr int subset[]={2,3};
static_assert(fnBottomVisible(reordered,4,0)==15,"restore full original order");
static_assert(fnBottomVisible(reordered,4,18)==12,"map by slot, not visual position");
static_assert(fnBottomVisible(reordered,4,31)==4,"unmanaged items never filtered");
static_assert(fnBottomVisible(subset,2,12)==3,"preserve a host with no visible candidates");
static_assert(fnBottomVisible(subset,2,4)==2,"single surviving tab");
static_assert(fnBottomVisible(subset,0,4)==0,"empty list");
