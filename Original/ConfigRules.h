#pragma once
// Pure rules shared by the native store and compile-time tests.
#ifdef __cplusplus
#define FN_RULE static constexpr
#else
#define FN_RULE static inline
#endif
typedef struct { int enabled, material, selection; } FNValues;
typedef enum { FNGlassTextAndIcon=0, FNGlassIconOnly=1, FNGlassTextOnly=2 } FNGlassMode;
FN_RULE int fnGlassModeValid(double mode){
    return mode>=FNGlassTextAndIcon && mode<=FNGlassTextOnly && (int)mode==mode;
}
FN_RULE int fnGlassShowsIcon(FNGlassMode mode){return mode!=FNGlassTextOnly;}
FN_RULE int fnGlassShowsText(FNGlassMode mode){return mode!=FNGlassIconOnly;}
enum { FNEnable=1, FNMaterial=2, FNSelection=4, FNFull=7, FNMaxBackup=65536 };
FN_RULE FNValues fnDefaults(void) {
    FNValues v={0,100,100}; return v;
}
FN_RULE FNValues fnEffectiveGlass(FNValues saved,int master) {
    if(!master)saved.enabled=0;
    return saved;
}
FN_RULE int fnPercent(double n) {
    return n>=0 && n<=100 && (int)n==n;
}
FN_RULE int fnApply(FNValues *dest, FNValues patch, unsigned mask, int replace) {
    if (!mask || mask>FNFull || ((mask&FNEnable) && patch.enabled!=0 && patch.enabled!=1) ||
        ((mask&FNMaterial) && !fnPercent(patch.material)) ||
        ((mask&FNSelection) && !fnPercent(patch.selection))) return 0;
    FNValues next=replace?fnDefaults():*dest;
    if(mask&FNEnable) next.enabled=patch.enabled;
    if(mask&FNMaterial) next.material=patch.material;
    if(mask&FNSelection) next.selection=patch.selection;
    *dest=next;
    return 1;
}
#undef FN_RULE
