#pragma once
#define NSEC_PER_MSEC 1000000ull
#define DISPATCH_TIME_NOW 0ull
unsigned long long dispatch_time(unsigned long long,long long);
void dispatch_after(unsigned long long,void *,void (^)(void));
