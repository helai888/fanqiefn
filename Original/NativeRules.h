#pragma once
static inline int fnCanQueue(int attached,int pending){return attached && !pending;}
static inline int fnCanApply(int attached,int sameWindow){return attached && sameWindow;}
static inline long fnNativeIndex(const long *types,unsigned long n,long selected){
    long result=-1;
    for(unsigned long i=0;i<n;i++){
        for(unsigned long j=0;j<i;j++)if(types[i]==types[j])return -1;
        if(types[i]==selected)result=(long)i;
    }
    return result;
}
