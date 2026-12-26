#pragma once
// Reject non-finite layout values before they reach a CALayer.
static inline double fnFooterExtent(double value){
    return value>0 && __builtin_isfinite(value)?value:0;
}
