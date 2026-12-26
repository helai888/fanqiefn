#include "../LaunchRules.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    FGLaunchState s={0};
    unsigned t=fgQueueLaunch(&s);
    assert(t && !fgQueueLaunch(&s)); // app + scene notifications coalesce
    assert(fgCheckLaunch(&s,t,0,0)==FGLaunchRetry);
    assert(fgCheckLaunch(&s,t,1,1)==FGLaunchShow); // no glass/table callbacks
    assert(!fgQueueLaunch(&s));
    assert(fgCheckLaunch(&s,t,2,1)==FGLaunchSkip);
    fgEndLaunch(&s,FGLaunchBackground);
    unsigned t2=fgQueueLaunch(&s);
    assert(t2 && t2!=t);
    assert(fgCheckLaunch(&s,t,3,1)==FGLaunchSkip); // expired foreground
    assert(fgCheckLaunch(&s,t2,0,1)==FGLaunchShow);
    fgEndLaunch(&s,FGLaunchBackground);
    t=fgQueueLaunch(&s);
    for(unsigned i=0;i<FGLaunchRetries;++i)assert(fgCheckLaunch(&s,t,i,0)==FGLaunchRetry);
    assert(fgCheckLaunch(&s,t,FGLaunchRetries,0)==FGLaunchSkip); // bounded wait
    t=fgQueueLaunch(&s);assert(t); // a later key-window event can try again
    fgEndLaunch(&s,FGLaunchEditor);
    assert(fgCheckLaunch(&s,t,0,1)==FGLaunchSkip && !fgQueueLaunch(&s));
    fgEndLaunch(&s,FGLaunchBackground);
    t=fgQueueLaunch(&s);assert(t);
    fgEndLaunch(&s,FGLaunchClose);
    assert(fgCheckLaunch(&s,t,1,1)==FGLaunchSkip);
    fgEndLaunch(&s,FGLaunchBackground);assert(!fgQueueLaunch(&s)); // X is session-only
    FGLaunchState cold={0};assert(fgQueueLaunch(&cold));
    puts("launch: foreground races, bounded retries, re-entry, close and editor pass");
}
