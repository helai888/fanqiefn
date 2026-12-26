#import "FNIconHost.h"
#import "ConfirmRules.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
static char ticketKey;
void FNEndObservation(UIView *bar){
    if(bar)objc_setAssociatedObject(bar,&ticketKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void FNObserveSelection(UIView *bar,void (^readCurrent)(void)){
    FNEndObservation(bar);
    if(!bar.window || bar.hidden || !readCurrent)return;
    NSObject *ticket=[NSObject new];
    objc_setAssociatedObject(bar,&ticketKey,ticket,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakBar=bar;
    __weak UIWindow *origin=bar.window;
    for(int i=0;fnConfirmDelay(i);i++){
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,fnConfirmDelay(i)*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            UIView *view=weakBar;
            if(!view)return;
            BOOL same=objc_getAssociatedObject(view,&ticketKey)==ticket;
            BOOL current=fnConfirmCurrent(view.window!=nil,view.window==origin,same,view.hidden);
            if(!same)return;
            if(!current || !fnConfirmDelay(i+1))FNEndObservation(view);
            if(current)readCurrent();
        });
    }
}
