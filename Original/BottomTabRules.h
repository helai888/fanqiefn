#pragma once
// Return the visible positions in host order. If the host has only a subset
// of configured tabs and all would be hidden, keep the whole host list.
#ifdef __cplusplus
static constexpr
#else
static inline
#endif
unsigned fnBottomVisible(const int *slots,unsigned count,unsigned hidden){
    unsigned visible=0;
    if(!count || count>16)return 0;
    for(unsigned i=0;i<count;i++){
        int slot=slots[i];
        if(slot<0 || slot>=5 || !(hidden & (1u<<slot)))visible|=1u<<i;
    }
    return visible?visible:(1u<<count)-1u;
}
