#pragma once

// The app, scene and key window may become active in any order. A delayed
// attempt belongs to one foreground session, not to a particular notification.
typedef struct {
    unsigned ticket;
    int pending, shown, muted;
} FGLaunchState;
typedef enum { FGLaunchSkip, FGLaunchRetry, FGLaunchShow } FGLaunchAction;
typedef enum { FGLaunchBackground, FGLaunchEditor, FGLaunchClose } FGLaunchEvent;
#ifdef FN_SOURCE_TARGET
enum { FGLaunchRetries = 29 };
#else
enum { FGLaunchRetries = 4, FGLaunchSeconds = 20 };
#endif

static inline unsigned fgQueueLaunch(FGLaunchState *s) {
    if(s->muted || s->shown || s->pending)return 0;
    s->pending=1;
    return ++s->ticket;
}
static inline FGLaunchAction fgCheckLaunch(FGLaunchState *s,unsigned ticket,unsigned attempt,int ready) {
    if(!s->pending || ticket!=s->ticket)return FGLaunchSkip;
    if(!ready && attempt<FGLaunchRetries)return FGLaunchRetry;
    s->pending=0;
    if(!ready)return FGLaunchSkip;
    s->shown=1;
    return FGLaunchShow;
}
static inline void fgEndLaunch(FGLaunchState *s,FGLaunchEvent event) {
    s->pending=0;
    s->shown=event!=FGLaunchBackground;
    if(event==FGLaunchClose)s->muted=1;
}
