#pragma once
enum {OBJC_ASSOCIATION_RETAIN_NONATOMIC=1};
void objc_setAssociatedObject(id,const void *,id,unsigned long);
id objc_getAssociatedObject(id,const void *);
