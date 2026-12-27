#pragma once
#ifdef __cplusplus
#define FN_ITEM static constexpr
#else
#define FN_ITEM static inline
#endif
// Keep the host's original hidden state; master only gates replica hiding.
FN_ITEM int fnItemHidden(int original,int master,int requested){
    return original || (master && requested);
}
#undef FN_ITEM
