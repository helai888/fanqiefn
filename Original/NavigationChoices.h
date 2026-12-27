#pragma once
// Five candidate tabs per bar. Bit i hides tab i. Launch 0 follows the app.
#ifdef __cplusplus
#define FN_NAV static constexpr
#else
#define FN_NAV static inline
#endif
enum { FNChoiceCount=5, FNAllHidden=(1<<FNChoiceCount)-1 };
typedef struct { int topHidden, bottomHidden, start; } FNNavigationSettings;
FN_NAV FNNavigationSettings fnEffectiveNavigation(FNNavigationSettings saved,int enabled){
    FNNavigationSettings defaults={0,0,0};
    return enabled?saved:defaults;
}
FN_NAV int fnSameNavigation(FNNavigationSettings a,FNNavigationSettings b){
    return a.topHidden==b.topHidden && a.bottomHidden==b.bottomHidden && a.start==b.start;
}
FN_NAV int fnChoiceNumber(double n,int max){
    return n>=0 && n<=max && (int)n==n;
}
FN_NAV int fnValidChoices(int top,int bottom,int launch){
    return top>=0 && top<FNAllHidden && bottom>=0 && bottom<FNAllHidden &&
        launch>=0 && launch<=FNChoiceCount && (!launch || !(bottom & (1<<(launch-1))));
}
#undef FN_NAV
